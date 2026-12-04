#!/usr/bin/env bash
set -euo pipefail
NS=pg-ha
PRIMARY="$(kubectl -n "$NS" exec postgres-0 -- patronictl -c /tmp/patroni.yml list -f json | python3 -c 'import json,sys; x=json.load(sys.stdin); print(next(m["Member"] for m in x if m["Role"]=="Leader"))')"
echo "Current leader: $PRIMARY"
read -r -p "Delete this primary pod and trigger failover? [y/N] " answer
[[ "$answer" == y || "$answer" == Y ]] || exit 0
kubectl -n "$NS" delete pod "$PRIMARY"
kubectl -n "$NS" wait --for=condition=Ready "pod/$PRIMARY" --timeout=360s
sleep 15
kubectl -n "$NS" exec postgres-0 -- patronictl -c /tmp/patroni.yml list
