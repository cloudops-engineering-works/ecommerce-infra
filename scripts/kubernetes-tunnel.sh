#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TF_ROOT="$ROOT/terraform/environments/lab"

: "${EXPECTED_AWS_ACCOUNT_ID:?Set EXPECTED_AWS_ACCOUNT_ID first}"

PROFILE=ecommerce-lab
REGION=eu-north-1
LOCAL_PORT="${LOCAL_PORT:-16443}"

export AWS_PAGER=""

ACCOUNT=$(aws sts get-caller-identity \
  --profile "$PROFILE" \
  --region "$REGION" \
  --query Account \
  --output text)

[[ "$ACCOUNT" == "$EXPECTED_AWS_ACCOUNT_ID" ]] || {
  echo "[FAIL] AWS account mismatch"
  exit 1
}

NODES=$(terraform -chdir="$TF_ROOT" \
  output -json kubernetes_instance_ids)

NODE="${1:-k8s-1}"

INSTANCE_ID=$(jq -er \
  --arg node "$NODE" '.[$node]' <<< "$NODES")

API_ENDPOINT=$(terraform -chdir="$TF_ROOT" \
  output -raw kubernetes_api_endpoint)

API_HOST="${API_ENDPOINT#https://}"
API_HOST="${API_HOST%:6443}"

PARAMETERS=$(jq -nc \
  --arg host "$API_HOST" \
  --arg local "$LOCAL_PORT" \
  '{host:[$host],portNumber:["6443"],localPortNumber:[$local]}')

echo "[INFO] SSM target: $NODE"
echo "[INFO] Kubernetes endpoint: $API_HOST"
echo "[INFO] Local port: $LOCAL_PORT"

exec aws ssm start-session \
  --target "$INSTANCE_ID" \
  --document-name AWS-StartPortForwardingSessionToRemoteHost \
  --parameters "$PARAMETERS" \
  --profile "$PROFILE" \
  --region "$REGION"
