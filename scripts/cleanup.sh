#!/usr/bin/env bash
set -euo pipefail
kind delete cluster --name pg-ha-lab
