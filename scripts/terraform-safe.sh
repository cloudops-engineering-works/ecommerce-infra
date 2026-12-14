#!/usr/bin/env bash

set -Eeuo pipefail
umask 077

readonly REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

export AWS_PROFILE=ecommerce-lab
export AWS_REGION=eu-north-1
export AWS_DEFAULT_REGION=eu-north-1
export AWS_PAGER=""

: "${EXPECTED_AWS_ACCOUNT_ID:?Set EXPECTED_AWS_ACCOUNT_ID first}"

if [[ ! "$EXPECTED_AWS_ACCOUNT_ID" =~ ^[0-9]{12}$ ]]; then
    echo "[FAIL] Invalid expected AWS account ID" >&2
    exit 1
fi

export EXPECTED_AWS_ACCOUNT_ID
export TF_VAR_expected_aws_account_id="$EXPECTED_AWS_ACCOUNT_ID"

fail() {
    echo "[FAIL] $*" >&2
    exit 1
}

[[ $# -eq 2 ]] || fail \
    "Usage: $0 {bootstrap|lab} {plan|apply|destroy}"

case "$1" in
    bootstrap)
        ROOT="$REPO_ROOT/terraform/bootstrap"
        ;;
    lab)
        ROOT="$REPO_ROOT/terraform/environments/lab"
        ;;
    *)
        fail "Unsupported Terraform root"
        ;;
esac

readonly ROOT
readonly ACTION="$2"

if [[ "$1" == "bootstrap" && "$ACTION" == "destroy" ]]; then
    echo "[FAIL] Bootstrap destruction is disabled" >&2
    exit 1
fi


case "$ACTION" in
    plan|apply|destroy) ;;
    *) fail "Unsupported operation" ;;
esac

# Prevent implicit Terraform CLI argument injection.
unset TF_CLI_ARGS
unset TF_CLI_ARGS_plan
unset TF_CLI_ARGS_apply
unset TF_CLI_ARGS_destroy

export TF_WORKSPACE=default

# Use the intended named login profile.
unset AWS_ACCESS_KEY_ID
unset AWS_SECRET_ACCESS_KEY
unset AWS_SESSION_TOKEN
unset AWS_SECURITY_TOKEN
unset AWS_ROLE_ARN
unset AWS_WEB_IDENTITY_TOKEN_FILE
unset AWS_CONTAINER_CREDENTIALS_RELATIVE_URI
unset AWS_CONTAINER_CREDENTIALS_FULL_URI

verify_identity() {
    local actual_account
    local profile_region

    actual_account="$(aws sts get-caller-identity \
        --profile "$AWS_PROFILE" \
        --region "$AWS_REGION" \
        --query Account \
        --output text \
        --cli-connect-timeout 10 \
        --cli-read-timeout 20)"

    [[ "$actual_account" == "$EXPECTED_AWS_ACCOUNT_ID" ]] ||
        fail "AWS account mismatch"

    profile_region="$(aws configure get region \
        --profile "$AWS_PROFILE")"

    [[ "$profile_region" == "$AWS_REGION" ]] ||
        fail "AWS profile region mismatch"

    echo "[PASS] AWS account and region verified"
}

preflight() {
    echo "[INFO] Running live AWS Free Plan preflight"

    bash "$REPO_ROOT/scripts/aws-preflight.sh"

    echo "[PASS] AWS Free Plan preflight completed"
}

confirm() {
    local answer

    read -rp "Type $1 to continue: " answer

    [[ "$answer" == "$1" ]] ||
        fail "Operation cancelled"
}

verify_identity

COMMON_ARGS=(
    -input=false
    -lock-timeout=30s
    "-var=expected_aws_account_id=$EXPECTED_AWS_ACCOUNT_ID"
    "-var=aws_region=$AWS_REGION"
    "-var=aws_profile=$AWS_PROFILE"
)

case "$ACTION" in
    plan)
        preflight

        terraform -chdir="$ROOT" plan \
            "${COMMON_ARGS[@]}" \
            -var="free_plan_confirmed=true"
        ;;

    apply|destroy)
        PLAN_DIR="$(mktemp -d)"
        trap 'rm -rf -- "$PLAN_DIR"' EXIT

        PLAN_FILE="$PLAN_DIR/reviewed.tfplan"

        if [[ "$ACTION" == "apply" ]]; then
            preflight

            terraform -chdir="$ROOT" plan \
                "${COMMON_ARGS[@]}" \
                -var="free_plan_confirmed=true" \
                -out="$PLAN_FILE"

            confirm APPLY

            verify_identity
            preflight
        else
            terraform -chdir="$ROOT" plan \
                "${COMMON_ARGS[@]}" \
                -destroy \
                -var="free_plan_confirmed=false" \
                -out="$PLAN_FILE"

            confirm DESTROY

            verify_identity
        fi

        terraform -chdir="$ROOT" apply \
            -input=false \
            -lock-timeout=30s \
            "$PLAN_FILE"
        ;;
esac
