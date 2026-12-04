#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
[[ -f .env ]] || { echo "Copy .env.example to .env and edit the passwords."; exit 1; }
set -a; source .env; set +a
for key in POSTGRES_PASSWORD REPLICATION_PASSWORD MINIO_ROOT_USER MINIO_ROOT_PASSWORD; do
  [[ -n "${!key:-}" ]] || { echo "$key is missing in .env"; exit 1; }
done
for value in "$POSTGRES_PASSWORD" "$REPLICATION_PASSWORD" "$MINIO_ROOT_PASSWORD"; do
  [[ "$value" != Replace_* ]] || { echo "Replace sample passwords in .env first."; exit 1; }
done
if ! kind get clusters | grep -qx pg-ha-lab; then kind create cluster --config kind/cluster.yaml; fi
docker build -t pg-ha-patroni:17 .
kind load docker-image pg-ha-patroni:17 --name pg-ha-lab
kubectl apply -f manifests/namespace.yaml
kubectl -n pg-ha create secret generic pg-ha-secrets \
  --from-literal=postgres-password="$POSTGRES_PASSWORD" \
  --from-literal=replication-password="$REPLICATION_PASSWORD" \
  --from-literal=minio-root-user="$MINIO_ROOT_USER" \
  --from-literal=minio-root-password="$MINIO_ROOT_PASSWORD" \
  --dry-run=client -o yaml | kubectl apply -f -
printf '"postgres" "%s"\n' "$POSTGRES_PASSWORD" > /tmp/pgbouncer-userlist.txt
kubectl -n pg-ha create secret generic pgbouncer-auth --from-file=userlist.txt=/tmp/pgbouncer-userlist.txt --dry-run=client -o yaml | kubectl apply -f -
rm -f /tmp/pgbouncer-userlist.txt
kubectl apply -f manifests/core.yaml
kubectl -n pg-ha rollout status statefulset/etcd --timeout=300s
kubectl apply -f manifests/minio.yaml
kubectl -n pg-ha rollout status deployment/minio --timeout=180s
kubectl -n pg-ha rollout status statefulset/postgres --timeout=600s
kubectl apply -f manifests/network.yaml
kubectl -n pg-ha rollout status deployment/haproxy --timeout=180s
kubectl -n pg-ha rollout status deployment/pgbouncer --timeout=180s
echo "Deployment submitted. Run ./scripts/validate.sh"
