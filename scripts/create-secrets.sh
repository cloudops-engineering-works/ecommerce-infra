#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

SECRET_DIR="$HOME/.ecommerce-secrets"

mkdir -p "$SECRET_DIR"
chmod 700 "$SECRET_DIR"

for secret in \
  postgres-superuser \
  postgres-replication \
  postgres-rewind \
  postgres-staging \
  postgres-production \
  patroni-api
do
  target="$SECRET_DIR/$secret"

  if [[ ! -s "$target" ]]; then
    openssl rand -hex 32 > "$target"
  fi

  chmod 600 "$target"
done

echo "[PASS] PostgreSQL credentials available in $SECRET_DIR"
