#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
INVENTORY="$ROOT/ansible/inventory/generated/hosts.yml"

export AWS_PROFILE=ecommerce-lab
export AWS_REGION=eu-north-1
export AWS_DEFAULT_REGION=eu-north-1
export AWS_PAGER=""

unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY
unset AWS_SESSION_TOKEN AWS_SECURITY_TOKEN
unset AWS_ROLE_ARN AWS_WEB_IDENTITY_TOKEN_FILE
unset AWS_CONTAINER_CREDENTIALS_RELATIVE_URI
unset AWS_CONTAINER_CREDENTIALS_FULL_URI

: "${EXPECTED_AWS_ACCOUNT_ID:?Account ID required}"

[[ "$EXPECTED_AWS_ACCOUNT_ID" =~ ^[0-9]{12}$ ]]

ACCOUNT="$(aws sts get-caller-identity \
  --query Account --output text)"

[[ "$ACCOUNT" == "$EXPECTED_AWS_ACCOUNT_ID" ]]

[[ -f "$INVENTORY" ]]

IDS_JSON="$(jq -ce '
  [
    .all.children |
    (.kubernetes.hosts, .postgresql.hosts) |
    .[] | .ansible_host
  ] |
  select(length == 6 and (unique | length) == 6) |
  select(all(.[]; test("^i-[0-9a-f]+$")))
' "$INVENTORY")"

mapfile -t IDS < <(jq -r '.[]' <<< "$IDS_JSON")

mkdir -p "$HOME/.ssh"
chmod 700 "$HOME/.ssh"

KNOWN_HOSTS="$HOME/.ssh/known_hosts"

touch "$KNOWN_HOSTS"
chmod 600 "$KNOWN_HOSTS"

TEMP_DIR="$(mktemp -d)"
trap 'rm -rf -- "$TEMP_DIR"' EXIT

for ID in "${IDS[@]}"; do

  echo "[INFO] Retrieving host key: $ID"

  COMMAND_ID="$(aws ssm send-command \
    --instance-ids "$ID" \
    --document-name AWS-RunShellScript \
    --parameters '{
      "commands": [
        "set -e",
        "cloud-init status --wait >/dev/null",
        "cat /etc/ssh/ssh_host_ed25519_key.pub"
      ]
    }' \
    --query Command.CommandId \
    --output text)"

  aws ssm wait command-executed \
    --command-id "$COMMAND_ID" \
    --instance-id "$ID"

  RESULT="$(aws ssm get-command-invocation \
    --command-id "$COMMAND_ID" \
    --instance-id "$ID" \
    --output json)"

  [[ "$(jq -r '.Status' <<< "$RESULT")" == "Success" ]]

  KEY="$(jq -r '.StandardOutputContent' <<< "$RESULT" |
    awk '$1 == "ssh-ed25519" {print $1, $2}')"

  [[ "$KEY" =~ ^ssh-ed25519\ [A-Za-z0-9+/=]+$ ]]

  printf '%s\n' "$KEY" > "$TEMP_DIR/$ID.pub"

  ssh-keygen -lf "$TEMP_DIR/$ID.pub"

  EXISTING="$(ssh-keygen -F "$ID" \
    -f "$KNOWN_HOSTS" 2>/dev/null || true)"

  if [[ -n "$EXISTING" ]]; then

    if ! awk -v key="$KEY" '
      $0 !~ /^#/ && ($2 " " $3) == key {found=1}
      END {exit !found}
    ' <<< "$EXISTING"; then
      echo "[FAIL] Existing host key mismatch: $ID"
      exit 1
    fi

    echo "[PASS] Existing host key verified: $ID"

  else

    printf '%s %s\n' "$ID" "$KEY" \
      >> "$TEMP_DIR/new-hosts"

  fi

done

if [[ -f "$TEMP_DIR/new-hosts" ]]; then
  cat "$TEMP_DIR/new-hosts" >> "$KNOWN_HOSTS"
fi

echo "[PASS] All six SSH host keys verified"
