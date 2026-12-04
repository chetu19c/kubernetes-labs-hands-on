# Kubernetes PostgreSQL High Availability Lab

A hands-on learning project for deploying and operating a highly available PostgreSQL 17 cluster on Kubernetes.

The lab is designed to demonstrate how PostgreSQL HA components work together: **Patroni** manages PostgreSQL roles and failover, **etcd** provides distributed consensus, **HAProxy** routes client traffic, **PgBouncer** pools connections, and **pgBackRest** manages backups and WAL archiving.

> **Status: documentation / implementation in progress.** This README describes the target architecture and planned exercises. Do not assume manifests or scripts are complete or production-ready until they are implemented and validated.

## Goals

- Build a Kubernetes lab with kind.
- Deploy a three-member etcd quorum and a PostgreSQL 17 cluster managed by Patroni.
- Understand leader election, synchronous/asynchronous replication, switchover, and failover.
- Route read-write and read-only connections through HAProxy.
- Use PgBouncer for connection pooling.
- Configure pgBackRest backups and WAL archiving to an S3-compatible MinIO repository.
- Practice backup validation, restore, and point-in-time recovery (PITR).
- Understand Kubernetes StatefulSets, Services, Secrets, probes, scheduling, and persistent volumes.

## Target architecture

```text
                   Applications / psql
                           |
                    HAProxy Service
                   /              \
          primary endpoint     replica endpoint
                   \              /
                    PgBouncer (pool)
                           |
             PostgreSQL 17 + Patroni
                /       |       \
              pg-0     pg-1     pg-2
                \       |       /
                  etcd quorum
                (3 members)

       pgBackRest backup + WAL archive
                    |
              MinIO (S3 API)
```

The diagram is logical: the exact Service topology and whether PgBouncer sits before or after HAProxy will be finalized in the deployment manifests.

## Components

| Component | Purpose |
|---|---|
| Kubernetes (kind) | Local Kubernetes cluster for the lab |
| PostgreSQL 17 | Database engine |
| Patroni | PostgreSQL HA orchestration and role management |
| etcd | Distributed configuration store and leader-election coordination |
| HAProxy | Routes connections to the current primary or eligible replicas |
| PgBouncer | Connection pooling |
| pgBackRest | Full/differential/incremental backups and WAL archiving |
| MinIO | S3-compatible backup repository for local practice |

## Prerequisites

- Linux workstation (Ubuntu is suitable) or another Docker-capable host.
- Docker Engine and Docker Compose plugin.
- `kubectl`, `kind`, and Git.
- Helm only if the eventual deployment uses Helm charts.
- Suggested starting allocation: 4 CPU cores, 8–12 GB RAM, and sufficient free disk for container images, database volumes, and backups.

Check your tools:

```bash
docker version
kubectl version --client
kind version
git --version
```

## Planned repository layout

The implementation is expected to follow a structure similar to:

```text
.
├── README.md
├── LICENSE
├── .gitignore
├── kind/
│   └── cluster.yaml
├── manifests/
│   ├── namespace.yaml
│   ├── etcd/
│   ├── postgres-patroni/
│   ├── haproxy/
│   ├── pgbouncer/
│   └── minio/
├── pgbackrest/
│   ├── configuration/
│   └── scripts/
├── scripts/
│   ├── deploy.sh
│   ├── validate.sh
│   └── cleanup.sh
└── docs/
    ├── architecture.md
    ├── failover-exercises.md
    └── backup-restore-pitr.md
```

This is a target layout, not a claim that every listed file is already present.

## Planned implementation workflow

1. Create a kind cluster and verify Kubernetes nodes are Ready.
2. Create the namespace, storage resources, and required Secrets.
3. Deploy etcd and verify quorum/health.
4. Deploy PostgreSQL with Patroni and persistent storage.
5. Verify that Patroni elects one primary and registers replicas.
6. Deploy HAProxy and validate primary/replica routing.
7. Deploy PgBouncer and test pooled application connections.
8. Deploy MinIO and configure pgBackRest repository access, backup, and WAL archiving.
9. Run controlled switchover and failover exercises; validate client reconnection and data consistency.
10. Restore a backup and practice PITR, then clean up the lab.

Commands and exact manifests will be documented alongside each implementation stage.

## Validation checklist

- [ ] All Kubernetes workloads become Ready.
- [ ] etcd has a healthy quorum.
- [ ] Patroni reports exactly one leader/primary.
- [ ] Replicas stream from the current primary.
- [ ] HAProxy write endpoint reaches only the current primary.
- [ ] HAProxy read endpoint reaches eligible replicas.
- [ ] PgBouncer accepts connections and reports expected pool state.
- [ ] pgBackRest can create and list a backup.
- [ ] WAL archiving is working.
- [ ] A failover completes and endpoints follow the new primary.
- [ ] A restore/PITR exercise succeeds and is verified with SQL checks.

## Important lab limitations

This project targets a **local kind cluster**. A multi-node kind cluster normally runs its Kubernetes nodes as containers on one physical host. Local-path or node-local persistent storage does not provide independent storage fault tolerance. Losing the host can therefore lose the entire lab, and Kubernetes rescheduling alone cannot recover a lost PostgreSQL data directory.

Patroni coordinates database HA; it is not a substitute for reliable storage, tested backups, fencing, or disaster recovery. Treat this as a learning environment, not a production reference architecture.

## Security notes

- Never commit real database passwords, cloud credentials, or MinIO access keys.
- Use Kubernetes Secrets or local ignored environment files for lab credentials.
- Base64-encoding a Kubernetes Secret is not encryption.
- Use separate, least-privilege credentials for database access and backup storage.

## Cleanup

When the lab is running, the kind cluster can be removed with:

```bash
kind delete cluster --name pg-ha-lab
```

## License

This project is licensed under the MIT License. See [LICENSE](LICENSE).
