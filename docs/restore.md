# Restore and PITR (destructive exercise)

Backups are written to MinIO. In this lab MinIO uses an ephemeral volume in the same kind cluster, so deleting the cluster deletes the backups too.

## Create a backup
Run `./scripts/backup.sh` and confirm pgBackRest reports a successful full backup.

## Restore outline
A restore overwrites PGDATA. Never run this against data you need.

1. Record the leader and backup metadata.
2. Stop the PostgreSQL StatefulSet: `kubectl -n pg-ha scale statefulset/postgres --replicas=0`.
3. Preserve the PVCs or discard this disposable lab.
4. Start a single recovery pod mounting the intended PVC and the same Secret. Ensure the target PGDATA is empty.
5. Run `pgbackrest --stanza=main restore` before Patroni starts. For PITR, use pgBackRest restore options such as `--type=time --target="YYYY-MM-DD HH:MM:SS" --target-action=promote`.
6. Verify the restored timeline, recovery state, row counts, and application consistency before rejoining replicas.

The recovery pod and exact PVC selection are intentionally left as a supervised manual task: an automated restore script can overwrite the wrong data directory. Rebuild/rejoin replicas only after validating the restored primary.
