#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORKSPACE="$(dirname "$ROOT")"

FAILED=0

for component in infra backend frontend gitops; do

  REPO="$WORKSPACE/ecommerce-$component"

  echo
  echo "===== ecommerce-$component ====="

  if ! git -C "$REPO" rev-parse \
    --is-inside-work-tree >/dev/null 2>&1; then

    echo "[FAIL] Repository missing"
    FAILED=1
    continue
  fi

  BRANCH="$(git -C "$REPO" branch --show-current)"
  COMMIT="$(git -C "$REPO" rev-parse --short HEAD)"

  echo "Branch: $BRANCH"
  echo "Commit: $COMMIT"

  if [[ "$BRANCH" != "main" ]]; then
    echo "[FAIL] Repository is not on main"
    FAILED=1
  fi

  if [[ -n "$(git -C "$REPO" status --porcelain)" ]]; then
    echo "[FAIL] Working tree is not clean"
    FAILED=1
  fi

  if ! git -C "$REPO" fetch origin main; then
    echo "[FAIL] Unable to verify remote main"
    FAILED=1
    continue
  fi

  if [[ "$(git -C "$REPO" rev-parse HEAD)" != \
        "$(git -C "$REPO" rev-parse FETCH_HEAD)" ]]; then
    echo "[FAIL] Local and remote revisions differ"
    FAILED=1
  fi

done

if [[ "$FAILED" -ne 0 ]]; then
  echo "[BLOCKED] Repository readiness checks failed"
  exit 1
fi

echo "[PASS] Repository revision checks completed"
