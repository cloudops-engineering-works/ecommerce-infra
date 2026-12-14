#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

: "${EXPECTED_AWS_ACCOUNT_ID:?Set expected AWS account ID}"

export AWS_PROFILE=ecommerce-lab
export AWS_REGION=eu-north-1
export AWS_PAGER=""
export ANSIBLE_CONFIG="$ROOT/ansible/ansible.cfg"

ACCOUNT=$(aws sts get-caller-identity \
  --query Account --output text)

[[ "$ACCOUNT" == "$EXPECTED_AWS_ACCOUNT_ID" ]]

source "$HOME/.venvs/ecommerce-ansible/bin/activate"

ansible-playbook ansible/playbooks/verify.yml

GROUPS_JSON=$(terraform \
  -chdir=terraform/environments/lab \
  output -json load_balancer_target_groups)

for NAME in application api database; do
  ARN=$(jq -er --arg name "$NAME" \
    '.[$name]' <<< "$GROUPS_JSON")

  echo "===== $NAME ====="

  aws elbv2 describe-target-health \
    --target-group-arn "$ARN" \
    --query 'TargetHealthDescriptions[].{
      Instance:Target.Id,
      Port:Target.Port,
      State:TargetHealth.State
    }' \
    --output table
done
