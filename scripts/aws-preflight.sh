
#!/usr/bin/env bash
#
# Read-only AWS account safety checks before provisioning.
# Usage: ./scripts/aws-preflight.sh

set -euo pipefail

readonly PROFILE="ecommerce-lab"
readonly REGION="eu-north-1"
readonly EXPECTED_ACCOUNT="${EXPECTED_AWS_ACCOUNT_ID:?Set EXPECTED_AWS_ACCOUNT_ID before running preflight}"
readonly MIN_CREDITS="20"

export AWS_PROFILE="$PROFILE"
export AWS_DEFAULT_REGION="$REGION"
export AWS_REGION="$REGION"
export AWS_PAGER=""

fail() {
  printf '[FAIL] %s\n' "$*" >&2
  exit 1
}

pass() {
  printf '[PASS] %s\n' "$*"
}

echo "========================================"
echo " AWS Infrastructure Preflight"
echo "========================================"

# 1. Verify dependencies.
for tool in aws python3; do
  command -v "$tool" >/dev/null 2>&1 \
    || fail "Required tool not found: $tool"
done

pass "Required tools are available"

# 2. Verify AWS authentication and account.
ACCOUNT_ID="$(
  aws sts get-caller-identity \
    --profile "$PROFILE" \
    --region "$REGION" \
    --query Account \
    --output text
)" || fail "AWS authentication failed"

[[ "$ACCOUNT_ID" == "$EXPECTED_ACCOUNT" ]] \
  || fail "Unexpected AWS account"

pass "AWS authentication and account verified"

# 3. Confirm the configured deployment region.
CONFIGURED_REGION="$(
  aws configure get region --profile "$PROFILE"
)" || fail "Unable to determine profile region"

[[ "$CONFIGURED_REGION" == "$REGION" ]] \
  || fail "Unexpected AWS profile region"

pass "AWS deployment region: $REGION"

# 4. Retrieve AWS Free Plan information.
PLAN_JSON="$(
  aws freetier get-account-plan-state \
    --profile "$PROFILE" \
    --region us-east-1 \
    --output json
)" || fail "Unable to retrieve AWS account plan"

# 5. Validate plan, expiration and credits.
if ! python3 - "$PLAN_JSON" "$MIN_CREDITS" "$EXPECTED_ACCOUNT" <<'PY'
import json
import sys
from decimal import Decimal
from datetime import datetime, timezone

def fail(message):
    print(f"[FAIL] {message}", file=sys.stderr)
    sys.exit(1)

try:
    plan = json.loads(sys.argv[1], parse_float=Decimal)
    minimum = Decimal(sys.argv[2])
    expected_account = sys.argv[3]

    if plan["accountId"] != expected_account:
        fail("Free Plan account mismatch")

    if plan["accountPlanType"] != "FREE":
        fail("Account is not on the Free Plan")

    print("[PASS] AWS account plan: FREE")

    if plan["accountPlanStatus"] != "ACTIVE":
        fail("AWS Free Plan is not active")

    print("[PASS] AWS account status: ACTIVE")

    expiration = datetime.fromisoformat(
        plan["accountPlanExpirationDate"]
    )

    now = datetime.now(timezone.utc)

    if expiration <= now:
        fail("AWS Free Plan has expired")

    print(f"[PASS] Plan expiration: {expiration.isoformat()}")

    credit_info = plan["accountPlanRemainingCredits"]

    if credit_info["unit"] != "USD":
        fail("Unexpected credit currency")

    credits = Decimal(str(credit_info["amount"]))

    if not credits.is_finite():
        fail("Invalid credit balance")

    print(f"[INFO] Remaining credits: ${credits:.2f}")
    print(f"[INFO] Minimum reserve:    ${minimum:.2f}")

    if credits <= minimum:
        fail("Remaining credits are at or below the reserve")

    print("[PASS] Sufficient remaining credits")

except (KeyError, ValueError, TypeError, ArithmeticError) as exc:
    fail(f"Invalid account plan response: {exc}")
PY
then
  fail "AWS Free Plan safety validation failed"
fi

echo "========================================"
echo "[PASS] All AWS preflight checks passed"
echo "========================================"
