#!/usr/bin/env bash
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORKSPACE="$(dirname "$ROOT")"

LOG_DIR="$HOME/.cache/ecommerce-regression/$(date +%Y%m%d-%H%M%S)"

mkdir -p "$LOG_DIR"
chmod 700 "$LOG_DIR"

PASSED=0
FAILED=0

declare -a FAILED_CHECKS=()

run_check() {
  local name="$1"
  shift

  printf '\n===== %s =====\n' "$name"

  if "$@" > "$LOG_DIR/$name.log" 2>&1; then
    echo "[PASS] $name"
    PASSED=$((PASSED + 1))
  else
    echo "[FAIL] $name"
    tail -n 25 "$LOG_DIR/$name.log"

    FAILED=$((FAILED + 1))
    FAILED_CHECKS+=("$name")
  fi
}

check_shell_scripts() {
  local directory="$1"

  while IFS= read -r -d '' script; do
    bash -n "$script" || return 1
  done < <(find "$directory" -type f -name '*.sh' -print0)
}

echo "===== INFRASTRUCTURE ====="

cd "$WORKSPACE/ecommerce-infra" || exit 1

run_check infra-git-diff git diff --check

run_check infra-terraform-format \
  terraform fmt -check -recursive terraform/

run_check infra-terraform-validate-bootstrap \
  terraform -chdir=terraform/bootstrap validate

run_check infra-terraform-validate-lab \
  terraform -chdir=terraform/environments/lab validate

run_check infra-shell \
  check_shell_scripts scripts

ANSIBLE_CONFIG="$PWD/ansible/ansible.cfg"
export ANSIBLE_CONFIG

if [[ -x "$HOME/.venvs/ecommerce-ansible/bin/ansible-playbook" ]]; then
  ANSIBLE_PLAYBOOK="$HOME/.venvs/ecommerce-ansible/bin/ansible-playbook"
else
  ANSIBLE_PLAYBOOK="ansible-playbook"
fi

for playbook in ansible/playbooks/*.yml; do

  run_check "infra-ansible-$(basename "$playbook" .yml)" \
    "$ANSIBLE_PLAYBOOK" \
    -i localhost, \
    --syntax-check "$playbook"

done

echo "===== BACKEND ====="

cd "$WORKSPACE/ecommerce-backend" || exit 1

run_check backend-git-diff git diff --check

run_check backend-dependencies npm ci

run_check backend-types \
  npx --no-install tsc --noEmit

run_check backend-audit \
  npm audit --omit=dev --audit-level=high

run_check backend-docker-build \
  docker build -t ecommerce-backend:regression .

echo "===== FRONTEND ====="

cd "$WORKSPACE/ecommerce-frontend" || exit 1

run_check frontend-git-diff git diff --check

run_check frontend-dependencies npm ci

run_check frontend-upgrade-validation \
  npm run upgrade:validate

run_check frontend-tests npm test

run_check frontend-lint npm run lint

run_check frontend-types npm run check-types

run_check frontend-audit \
  npm audit --omit=dev --audit-level=high

run_check frontend-docker-build \
  docker build \
  --build-arg NEXT_PUBLIC_SITE_URL=http://localhost:3001 \
  --build-arg NEXT_PUBLIC_SITE_NAME=Ecommerce-Lab \
  -t ecommerce-frontend:regression .

echo "===== GITOPS ====="

cd "$WORKSPACE/ecommerce-gitops" || exit 1

run_check gitops-git-diff git diff --check

run_check gitops-validation \
  bash scripts/validate.sh

echo
echo "========================================"
echo "REGRESSION TEST SUMMARY"
echo "========================================"
echo "Passed: $PASSED"
echo "Failed: $FAILED"
echo "Logs:   $LOG_DIR"

if (( FAILED > 0 )); then
  printf '\nFailed checks:\n'
  printf ' - %s\n' "${FAILED_CHECKS[@]}"

  echo
  echo "[BLOCKED] Deployment readiness checks failed"
  exit 1
fi

echo "[PASS] All selected regression checks completed"
