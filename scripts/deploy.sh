#!/bin/bash
# Pull latest code and restart Airflow with zero-downtime rolling update.
# Run on the EC2 instance or called via SSH from GitHub Actions.
set -euo pipefail

APP_DIR="${APP_DIR:-/home/ubuntu/data-infra}"

echo "=== Deploy started: $(date) ==="
cd "$APP_DIR"

git fetch origin
git reset --hard origin/main

# Rebuild image if Dockerfile or requirements changed
if git diff HEAD@{1} --name-only | grep -qE 'Dockerfile|requirements\.txt'; then
  echo "Dependencies changed — rebuilding image..."
  docker compose build --no-cache
fi

# Rolling restart: scheduler and workers pick up new DAGs automatically;
# restart webserver to apply any image changes.
docker compose up -d --no-deps --build airflow-webserver
docker compose up -d --no-deps airflow-scheduler
docker compose up -d --no-deps airflow-worker

# Remove dangling images
docker image prune -f

echo "=== Deploy complete: $(date) ==="
docker compose ps
