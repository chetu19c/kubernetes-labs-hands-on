#!/usr/bin/env bash
set -euo pipefail
NS=pg-ha
set -a; source .env; set +a
LEADER="$(kubectl -n "$NS" exec postgres-0 -- patronictl -c /tmp/patroni.yml list -f json | python3 -c 'import json,sys; x=json.load(sys.stdin); print(next(m["Member"] for m in x if m["Role"]=="Leader"))')"
kubectl -n "$NS" run minio-mc --rm -i --restart=Never --image=minio/mc:RELEASE.2025-02-21T16-00-46Z --command -- sh -c "mc alias set lab http://minio.pg-ha.svc.cluster.local:9000 '$MINIO_ROOT_USER' '$MINIO_ROOT_PASSWORD' && mc mb --ignore-existing lab/pgbackrest"
kubectl -n "$NS" exec "$LEADER" -- pgbackrest --stanza=main stanza-create
kubectl -n "$NS" exec "$LEADER" -- pgbackrest --stanza=main check
kubectl -n "$NS" exec "$LEADER" -- pgbackrest --stanza=main --type=full backup
kubectl -n "$NS" exec "$LEADER" -- pgbackrest --stanza=main info
