#!/usr/bin/env bash
# Creates the Kubernetes Secrets the apps read through envFrom.
#
# Run once after the cluster is up and Argo CD has created the namespaces
# (staging, production), before the first application sync. Safe to re-run:
# a Secret that already exists is left alone, so passwords never change by
# accident. Nothing here is written to Git.
#
# Needs: kubectl pointing at the cluster, terraform state for the DB address.
#   KUBECONFIG=~/.kube/ecommerce ./scripts/create-secrets.sh
#
# The generated database passwords are also saved to a 0600 file under
# ~/.ecommerce-secrets/ so the PostgreSQL setup can create matching users.
set -euo pipefail

TF_DIR="$(cd "$(dirname "$0")/../terraform/environments/production" && pwd)"
DB_HOST="$(terraform -chdir="$TF_DIR" output -raw postgres_primary_private_ip)"
STATE_DIR="${HOME}/.ecommerce-secrets"
SUPERADMIN_USERNAME="${SUPERADMIN_USERNAME:-superadmin}"

umask 077
mkdir -p "$STATE_DIR"

rand() { openssl rand -base64 36 | tr -d '/+=\n' | cut -c1-32; }

for env in staging production; do
  kubectl get namespace "$env" >/dev/null 2>&1 || kubectl create namespace "$env"
  creds="$STATE_DIR/$env.env"

  if [ ! -f "$creds" ]; then
    {
      echo "DB_PASSWORD=$(rand)"
      echo "COOKIE_SECRET=$(rand)"
      echo "SUPERADMIN_PASSWORD=$(rand)"
      echo "REVALIDATION_SECRET=$(rand)"
    } > "$creds"
  fi
  # shellcheck disable=SC1090
  . "$creds"

  if kubectl -n "$env" get secret ecommerce-backend-secrets >/dev/null 2>&1; then
    echo "[$env] ecommerce-backend-secrets exists, skipping"
  else
    kubectl -n "$env" create secret generic ecommerce-backend-secrets \
      --from-literal=DB_HOST="$DB_HOST" \
      --from-literal=DB_PORT=5432 \
      --from-literal=DB_NAME="ecommerce_${env}" \
      --from-literal=DB_SCHEMA=public \
      --from-literal=DB_USERNAME="ecommerce_${env}" \
      --from-literal=DB_PASSWORD="$DB_PASSWORD" \
      --from-literal=COOKIE_SECRET="$COOKIE_SECRET" \
      --from-literal=SUPERADMIN_USERNAME="$SUPERADMIN_USERNAME" \
      --from-literal=SUPERADMIN_PASSWORD="$SUPERADMIN_PASSWORD"
  fi

  if kubectl -n "$env" get secret ecommerce-frontend-secrets >/dev/null 2>&1; then
    echo "[$env] ecommerce-frontend-secrets exists, skipping"
  else
    kubectl -n "$env" create secret generic ecommerce-frontend-secrets \
      --from-literal=REVALIDATION_SECRET="$REVALIDATION_SECRET"
  fi
done

echo "Done. Credentials for the database setup are in $STATE_DIR"
