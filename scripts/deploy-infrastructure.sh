#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

TF_ROOT="$ROOT/terraform/environments/lab"

: "${EXPECTED_AWS_ACCOUNT_ID:?Set expected AWS account ID}"

if [[ "${1:-}" != "--deploy" ]]; then
  echo "Usage: $0 --deploy"
  echo "This provisions billable AWS resources."
  exit 1
fi

export AWS_PROFILE=ecommerce-lab
export AWS_REGION=eu-north-1
export AWS_DEFAULT_REGION=eu-north-1
export AWS_PAGER=""
export ANSIBLE_CONFIG="$ROOT/ansible/ansible.cfg"

source "$HOME/.venvs/ecommerce-ansible/bin/activate"

for cmd in terraform aws jq ansible-playbook session-manager-plugin
do
  command -v "$cmd" >/dev/null
done

test -x scripts/enroll-ssh-hostkeys.sh

scripts/aws-preflight.sh
scripts/create-secrets.sh

scripts/terraform-safe.sh lab apply

mapfile -t IDS < <(
  terraform -chdir="$TF_ROOT" output -json ansible_nodes |
    jq -r '.[][] | .instance_id'
)

[[ "${#IDS[@]}" -eq 6 ]]

aws ec2 wait instance-status-ok \
  --instance-ids "${IDS[@]}"

CSV=$(IFS=,; echo "${IDS[*]}")

READY=false

for attempt in $(seq 1 60); do
  ONLINE=$(aws ssm describe-instance-information \
    --filters "Key=InstanceIds,Values=$CSV" \
    --query "length(InstanceInformationList[?PingStatus=='Online'])" \
    --output text)

  echo "[INFO] SSM Online: $ONLINE/6"

  if [[ "$ONLINE" == "6" ]]; then
    READY=true
    break
  fi

  sleep 15
done

[[ "$READY" == true ]] || {
  echo "[FAIL] SSM readiness timeout"
  echo "AWS resources may still be running."
  exit 1
}

python3 ansible/inventory/generate.py

scripts/enroll-ssh-hostkeys.sh

ansible-playbook ansible/playbooks/site.yml

scripts/configure-kubeconfig.sh

ansible-playbook ansible/playbooks/verify.yml

echo "[PASS] Infrastructure configuration completed"
echo "[INFO] HA acceptance testing is still required"
echo "[INFO] AWS resources are running and consuming credits"
