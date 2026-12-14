#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

cd "$ROOT"

if [[ "${1:-}" != "--destroy" ]]; then
  echo "Usage: $0 --destroy"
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

echo "WARNING: This will destroy the lab infrastructure."
echo "Database contents and local Kubernetes storage may be lost."
echo "Confirm that required backups have been preserved."

read -r -p "Type DESTROY-LAB to continue: " CONFIRM

[[ "$CONFIRM" == "DESTROY-LAB" ]]

bash scripts/terraform-safe.sh lab destroy

echo "[PASS] Terraform destroy command completed"
echo "Run the residual resource audit."
