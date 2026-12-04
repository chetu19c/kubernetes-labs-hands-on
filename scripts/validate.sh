#!/usr/bin/env bash
set -euo pipefail
kubectl -n pg-ha get pods -o wide
echo
kubectl -n pg-ha exec postgres-0 -- patronictl -c /tmp/patroni.yml list
echo
kubectl -n pg-ha get svc
