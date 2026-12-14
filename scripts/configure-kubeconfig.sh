#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

CONFIG="$HOME/.kube/ecommerce-lab.yaml"
LOCAL_PORT="${LOCAL_PORT:-16443}"

test -s "$CONFIG"

API_ENDPOINT=$(terraform \
  -chdir="$ROOT/terraform/environments/lab" \
  output -raw kubernetes_api_endpoint)

API_HOST="${API_ENDPOINT#https://}"
API_HOST="${API_HOST%:6443}"

CLUSTER=$(kubectl \
  --kubeconfig "$CONFIG" \
  config view --minify \
  -o jsonpath='{.contexts[0].context.cluster}')

kubectl --kubeconfig "$CONFIG" \
  config set-cluster "$CLUSTER" \
  --server="https://127.0.0.1:$LOCAL_PORT" \
  --tls-server-name="$API_HOST" \
  --insecure-skip-tls-verify=false

chmod 600 "$CONFIG"

echo "[PASS] Lab kubeconfig configured"
