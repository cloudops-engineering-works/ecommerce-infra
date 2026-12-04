#!/usr/bin/env bash
# Creates the Kubernetes Secrets the apps read through envFrom.
#
# Run once after the cluster is up and Argo CD has created the namespaces
# (staging, production), before the first application sync. Safe to re-run:
# a Secret that already exists is left alone, so passwords never change by
# accident. Nothing here is written to Git.
#
# Two steps, because the database comes before the cluster:
#   ./scripts/create-secrets.sh --generate-only
#       Only writes the passwords to ~/.ecommerce-secrets/ (mode 0600).
#       Run it first; the PostgreSQL playbook reads those files.
#   KUBECONFIG=~/.kube/ecommerce ./scripts/create-secrets.sh
#       Also creates the Kubernetes Secrets (needs kubectl and the
#       terraform state for the database address).
set -euo pipefail

GENERATE_ONLY=false
[ "${1:-}" = "--generate-only" ] && GENERATE_ONLY=true

TF_DIR="$(cd "$(dirname "$0")/../terraform/environments/production" && pwd)"
STATE_DIR="${HOME}/.ecommerce-secrets"
SUPERADMIN_USERNAME="${SUPERADMIN_USERNAME:-superadmin}"

umask 077
mkdir -p "$STATE_DIR"

rand() { openssl rand -base64 36 | tr -d '/+=\n' | cut -c1-32; }

if [ ! -f "$STATE_DIR/postgres.env" ]; then
  echo "REPLICATION_PASSWORD=$(rand)" > "$STATE_DIR/postgres.env"
fi

if [ ! -f "$STATE_DIR/monitoring.env" ]; then
  echo "GRAFANA_ADMIN_PASSWORD=$(rand)" > "$STATE_DIR/monitoring.env"
fi

if [ "$GENERATE_ONLY" = false ]; then
  DB_HOST="$(terraform -chdir="$TF_DIR" output -raw postgres_primary_private_ip)"
fi

for env in staging production; do
  creds="$STATE_DIR/$env.env"

  if [ ! -f "$creds" ]; then
    {
      echo "DB_PASSWORD=$(rand)"
      echo "COOKIE_SECRET=$(rand)"
      echo "SUPERADMIN_PASSWORD=$(rand)"
      echo "REVALIDATION_SECRET=$(rand)"
    } > "$creds"
  fi
  [ "$GENERATE_ONLY" = true ] && continue
  # shellcheck disable=SC1090
  . "$creds"
  kubectl get namespace "$env" >/dev/null 2>&1 || kubectl create namespace "$env"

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

if [ "$GENERATE_ONLY" = false ]; then
  # shellcheck disable=SC1091
  . "$STATE_DIR/monitoring.env"
  kubectl get namespace monitoring >/dev/null 2>&1 || kubectl create namespace monitoring
  if kubectl -n monitoring get secret grafana-admin >/dev/null 2>&1; then
    echo "[monitoring] grafana-admin exists, skipping"
  else
    kubectl -n monitoring create secret generic grafana-admin \
      --from-literal=admin-user=admin \
      --from-literal=admin-password="$GRAFANA_ADMIN_PASSWORD"
  fi
fi

echo "Done. Credentials are in $STATE_DIR"
