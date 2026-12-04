#!/usr/bin/env bash
set -euo pipefail
: "${POSTGRES_PASSWORD:?missing POSTGRES_PASSWORD}"
: "${REPLICATION_PASSWORD:?missing REPLICATION_PASSWORD}"
: "${PATRONI_NAME:?missing PATRONI_NAME}"
: "${POD_IP:?missing POD_IP}"
cat > /tmp/patroni.yml <<EOF
scope: pg-ha
namespace: /service/
name: ${PATRONI_NAME}
restapi:
  listen: 0.0.0.0:8008
  connect_address: ${POD_IP}:8008
etcd3:
  hosts:
    - etcd-0.etcd.pg-ha.svc.cluster.local:2379
    - etcd-1.etcd.pg-ha.svc.cluster.local:2379
    - etcd-2.etcd.pg-ha.svc.cluster.local:2379
bootstrap:
  dcs:
    ttl: 30
    loop_wait: 10
    retry_timeout: 10
    maximum_lag_on_failover: 1048576
    postgresql:
      use_pg_rewind: true
      use_slots: true
      parameters:
        wal_level: replica
        hot_standby: "on"
        max_wal_senders: 10
        max_replication_slots: 10
        wal_log_hints: "on"
        archive_mode: "on"
        archive_command: 'pgbackrest --config=/tmp/pgbackrest.conf --stanza=main archive-push %p'
        archive_timeout: 60
  initdb:
    - encoding: UTF8
    - data-checksums
  users:
    postgres:
      password: ${POSTGRES_PASSWORD}
      options: [superuser, createdb]
    replicator:
      password: ${REPLICATION_PASSWORD}
      options: [replication]
postgresql:
  listen: 0.0.0.0:5432
  connect_address: ${POD_IP}:5432
  data_dir: /var/lib/postgresql/data/pgdata
  bin_dir: /usr/lib/postgresql/17/bin
  authentication:
    superuser:
      username: postgres
      password: ${POSTGRES_PASSWORD}
    replication:
      username: replicator
      password: ${REPLICATION_PASSWORD}
  pg_hba:
    - host all all 0.0.0.0/0 scram-sha-256
    - host replication replicator 0.0.0.0/0 scram-sha-256
EOF
cat > /tmp/pgbackrest.conf <<EOF
[global]
repo1-type=s3
repo1-path=/pgbackrest
repo1-s3-endpoint=minio.pg-ha.svc.cluster.local:9000
repo1-s3-bucket=pgbackrest
repo1-s3-region=us-east-1
repo1-s3-key=${MINIO_ROOT_USER}
repo1-s3-key-secret=${MINIO_ROOT_PASSWORD}
repo1-s3-uri-style=path
repo1-s3-verify-tls=n
repo1-retention-full=2
start-fast=y
process-max=2
log-level-console=info
[main]
pg1-path=/var/lib/postgresql/data/pgdata
EOF
exec patroni /tmp/patroni.yml
