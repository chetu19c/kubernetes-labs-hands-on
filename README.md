# PostgreSQL 17 HA on Kubernetes

Local hands-on lab: PostgreSQL 17 + Patroni + etcd + HAProxy + PgBouncer + pgBackRest + MinIO.

> Learning environment only. Manifests and scripts are provided as a starting implementation and have not been executed on your workstation. Validate image availability, Kubernetes behavior, and backup/restore before use.

## Topology
- 3 PostgreSQL/Patroni pods, each with a PVC.
- 3 etcd members as Patroni DCS.
- HAProxy TCP 5000 = current primary; TCP 5001 = replicas.
- PgBouncer TCP 6432 pools writes through HAProxy primary.
- MinIO provides an in-cluster S3 endpoint for pgBackRest.
- kind: one control-plane and three workers.

## Prerequisites
Docker, kubectl, kind, Git; 4 CPU, 10 GB RAM and 20 GB free disk recommended.

## Deploy
```bash
git clone https://github.com/chetu19c/kubernetes-labs-hands-on.git
cd kubernetes-labs-hands-on
cp .env.example .env
# Edit .env and replace all sample passwords.
./scripts/deploy.sh
```

Connect:
```bash
set -a; source .env; set +a
kubectl -n pg-ha port-forward svc/haproxy 5000:5000
# second terminal:
PGPASSWORD="$POSTGRES_PASSWORD" psql -h 127.0.0.1 -p 5000 -U postgres -d postgres
```
PgBouncer: `kubectl -n pg-ha port-forward svc/pgbouncer 6432:6432`, then connect to port 6432.

## Operations
```bash
./scripts/validate.sh
./scripts/failover.sh
./scripts/backup.sh
./scripts/cleanup.sh
```

See docs/restore.md for the manual destructive restore/PITR outline.

## Limitations and safety
kind nodes share one physical host. Local PVCs and MinIO's local storage are not independent failure domains; deleting the kind cluster destroys the lab data and backups. Patroni handles PostgreSQL role management, not storage recovery. Do not use this topology in production. Production requires independent durable storage, off-site backups, TLS, secret management, network policies, resource sizing, monitoring, fencing, and tested DR.

Never commit .env or real credentials. Kubernetes Secret values are not encrypted merely because they are base64 encoded.
