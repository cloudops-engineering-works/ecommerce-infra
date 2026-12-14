
#!/usr/bin/env bash
#
# Automated tests for aws-preflight.sh.
# Uses a mock AWS CLI. No real AWS API calls.
#
# Usage: ./scripts/test-aws-preflight.sh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PREFLIGHT="$SCRIPT_DIR/aws-preflight.sh"

TEST_DIR="$(mktemp -d)"
trap 'rm -rf -- "$TEST_DIR"' EXIT

PASSED=0
FAILED=0
TOTAL=0

export EXPECTED_AWS_ACCOUNT_ID="111111111111"

if [[ ! -f "$PREFLIGHT" ]]; then
  echo "[FAIL] Preflight script not found"
  exit 1
fi

mkdir -p "$TEST_DIR/bin"

# Create a mock AWS CLI.
cat > "$TEST_DIR/bin/aws" <<'MOCK'
#!/usr/bin/env bash

set -euo pipefail

SCENARIO="${MOCK_SCENARIO:-valid}"
ACCOUNT="111111111111"

# Simulate AWS STS.
if [[ "${1:-}" == "sts" ]]; then

  if [[ "$SCENARIO" == "auth_failure" ]]; then
    echo "Simulated authentication failure" >&2
    exit 255
  fi

  if [[ "$SCENARIO" == "wrong_account" ]]; then
    echo "222222222222"
  else
    echo "$ACCOUNT"
  fi

  exit 0
fi

# Simulate AWS profile configuration.
if [[ "${1:-}" == "configure" ]]; then

  if [[ "$SCENARIO" == "wrong_region" ]]; then
    echo "eu-west-1"
  else
    echo "eu-north-1"
  fi

  exit 0
fi

# Simulate AWS Free Tier API.
if [[ "${1:-}" == "freetier" ]]; then

  if [[ "$SCENARIO" == "api_failure" ]]; then
    echo "Simulated Free Tier API failure" >&2
    exit 255
  fi

  if [[ "$SCENARIO" == "malformed_json" ]]; then
    echo "{invalid-json"
    exit 0
  fi

  python3 - "$SCENARIO" <<'PY'
import json
import sys
from datetime import datetime, timedelta, timezone

scenario = sys.argv[1]
now = datetime.now(timezone.utc)

plan = {
    "accountId": "111111111111",
    "accountPlanType": "FREE",
    "accountPlanStatus": "ACTIVE",
    "accountPlanRemainingCredits": {
        "amount": 137.968218,
        "unit": "USD"
    },
    "accountPlanExpirationDate": (
        now + timedelta(days=180)
    ).isoformat()
}

if scenario == "low_credits":
    plan["accountPlanRemainingCredits"]["amount"] = 10

elif scenario == "exact_reserve":
    plan["accountPlanRemainingCredits"]["amount"] = 20

elif scenario == "paid_plan":
    plan["accountPlanType"] = "PAID"

elif scenario == "inactive_plan":
    plan["accountPlanStatus"] = "INACTIVE"

elif scenario == "expired_plan":
    plan["accountPlanExpirationDate"] = (
        now - timedelta(days=1)
    ).isoformat()

elif scenario == "wrong_currency":
    plan["accountPlanRemainingCredits"]["unit"] = "EUR"

elif scenario == "plan_account_mismatch":
    plan["accountId"] = "222222222222"

elif scenario == "missing_credits":
    del plan["accountPlanRemainingCredits"]

print(json.dumps(plan))
PY

  exit 0
fi

echo "Unexpected mock AWS command: $*" >&2
exit 99
MOCK

chmod +x "$TEST_DIR/bin/aws"

# Use the mock AWS CLI instead of the real AWS CLI.
export PATH="$TEST_DIR/bin:$PATH"

run_test() {
  local name="$1"
  local scenario="$2"
  local expected="$3"
  local expected_message="$4"

  local output
  local actual

  TOTAL=$((TOTAL + 1))

  if output="$(
    MOCK_SCENARIO="$scenario" \
      bash "$PREFLIGHT" 2>&1
  )"; then
    actual=0
  else
    actual=$?
  fi

  if [[ "$actual" -eq "$expected" ]] &&
     [[ "$output" == *"$expected_message"* ]]; then

    PASSED=$((PASSED + 1))

    printf '[PASS] %-30s exit=%s\n' \
      "$name" "$actual"

  else

    FAILED=$((FAILED + 1))

    printf '[FAIL] %s\n' "$name"
    printf '       Expected exit: %s\n' "$expected"
    printf '       Actual exit:   %s\n' "$actual"
    printf '       Expected message: %s\n' \
      "$expected_message"
    printf '%s\n' "$output"

  fi
}

echo "============================================"
echo " AWS Preflight Automated Test Suite"
echo "============================================"

run_test \
  "Valid Free Plan account" \
  "valid" 0 \
  "All AWS preflight checks passed"

run_test \
  "Insufficient credits" \
  "low_credits" 1 \
  "Remaining credits are at or below the reserve"

run_test \
  "Incorrect AWS account" \
  "wrong_account" 1 \
  "Unexpected AWS account"

run_test \
  "Incorrect region" \
  "wrong_region" 1 \
  "Unexpected AWS profile region"

run_test \
  "Authentication failure" \
  "auth_failure" 1 \
  "AWS authentication failed"

run_test \
  "Paid Plan account" \
  "paid_plan" 1 \
  "Account is not on the Free Plan"

run_test \
  "Expired Free Plan" \
  "expired_plan" 1 \
  "AWS Free Plan has expired"

run_test \
  "Malformed API response" \
  "malformed_json" 1 \
  "Invalid account plan response"

run_test \
  "Inactive Free Plan" \
  "inactive_plan" 1 \
  "AWS Free Plan is not active"

run_test \
  "Free Tier API failure" \
  "api_failure" 1 \
  "Unable to retrieve AWS account plan"

run_test \
  "Credits exactly at reserve" \
  "exact_reserve" 1 \
  "Remaining credits are at or below the reserve"

run_test \
  "Unexpected currency" \
  "wrong_currency" 1 \
  "Unexpected credit currency"

run_test \
  "Free Plan account mismatch" \
  "plan_account_mismatch" 1 \
  "Free Plan account mismatch"

run_test \
  "Missing credit information" \
  "missing_credits" 1 \
  "Invalid account plan response"

echo "============================================"
printf 'Total tests:  %s\n' "$TOTAL"
printf 'Passed:       %s\n' "$PASSED"
printf 'Failed:       %s\n' "$FAILED"
echo "============================================"

if [[ "$FAILED" -ne 0 ]]; then
  echo "[FAIL] Automated test suite failed"
  exit 1
fi

echo "[PASS] All automated tests passed"
exit 0
