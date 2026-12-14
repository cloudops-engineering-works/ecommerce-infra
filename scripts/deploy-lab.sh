#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

cd "$ROOT"

if [[ "${1:-}" != "--deploy" ]]; then
  echo "Deployment blocked."
  echo "Usage: $0 --deploy"
  exit 1
fi

: "${EXPECTED_AWS_ACCOUNT_ID:?Account ID required}"

export AWS_PROFILE=ecommerce-lab
export AWS_REGION=eu-north-1

unset AWS_ACCESS_KEY_ID
unset AWS_SECRET_ACCESS_KEY
unset AWS_SESSION_TOKEN

ACCOUNT="$(aws sts get-caller-identity \
  --query Account \
  --output text)"

[[ "$ACCOUNT" == "$EXPECTED_AWS_ACCOUNT_ID" ]]

bash scripts/check-readiness.sh

echo
echo "AWS region: $AWS_REGION"
echo "This operation will consume AWS credits."
echo "Confirm that all four repositories passed regression testing."

read -r -p "Type DEPLOY-LAB to continue: " CONFIRM

[[ "$CONFIRM" == "DEPLOY-LAB" ]]

bash scripts/deploy-infrastructure.sh --deploy

echo
echo "[PASS] Infrastructure deployment stage completed"
echo "Next: establish the SSM Kubernetes API tunnel."
echo "Then verify cluster identity and bootstrap GitOps."
