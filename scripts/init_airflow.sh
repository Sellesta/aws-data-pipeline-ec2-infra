#!/bin/bash
# One-time Airflow initialisation: migrate DB and create default connections.
# Safe to re-run; idempotent.
set -euo pipefail

APP_DIR="${APP_DIR:-/home/ubuntu/data-infra}"
cd "$APP_DIR"

echo "Running DB migration..."
docker compose run --rm airflow-init

echo "Creating aws_default connection (uses EC2 instance role)..."
docker compose exec airflow-webserver airflow connections add 'aws_default' \
  --conn-type 'aws' \
  --conn-extra '{"region_name": "'"${AWS_DEFAULT_REGION:-us-east-1}"'"}' \
  || echo "aws_default already exists, skipping."

echo "Init complete."
