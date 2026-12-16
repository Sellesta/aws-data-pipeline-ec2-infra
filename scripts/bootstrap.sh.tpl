#!/bin/bash
set -euo pipefail
exec > /var/log/bootstrap.log 2>&1

echo "=== Bootstrap started: $(date) ==="

# ── System packages ───────────────────────────────────────────────────────────
apt-get update -y
apt-get install -y \
  apt-transport-https \
  ca-certificates \
  curl \
  gnupg \
  git \
  lsb-release \
  unzip \
  python3-pip

# ── Docker ────────────────────────────────────────────────────────────────────
curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
  | gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg

echo "deb [arch=amd64 signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] \
  https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" \
  > /etc/apt/sources.list.d/docker.list

apt-get update -y
apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin

systemctl enable docker
systemctl start docker
usermod -aG docker ubuntu

# ── AWS CLI v2 ────────────────────────────────────────────────────────────────
curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o /tmp/awscliv2.zip
unzip -q /tmp/awscliv2.zip -d /tmp
/tmp/aws/install
rm -rf /tmp/aws /tmp/awscliv2.zip

# ── Clone repo ────────────────────────────────────────────────────────────────
cd /home/ubuntu
sudo -u ubuntu git clone "${github_repo_url}" data-infra
cd data-infra

# ── Create .env ───────────────────────────────────────────────────────────────
cat > .env << 'ENVEOF'
AIRFLOW_UID=50000
AIRFLOW__CORE__EXECUTOR=CeleryExecutor
AIRFLOW__DATABASE__SQL_ALCHEMY_CONN=postgresql+psycopg2://${db_username}:${db_password}@${rds_endpoint}/${db_name}
AIRFLOW__CELERY__RESULT_BACKEND=db+postgresql://${db_username}:${db_password}@${rds_endpoint}/${db_name}
AIRFLOW__CELERY__BROKER_URL=redis://:@redis:6379/0
AIRFLOW__CORE__FERNET_KEY=${airflow_fernet_key}
AIRFLOW__CORE__DAGS_ARE_PAUSED_AT_CREATION=true
AIRFLOW__CORE__LOAD_EXAMPLES=false
AIRFLOW__API__AUTH_BACKENDS=airflow.api.auth.backend.basic_auth,airflow.api.auth.backend.session
AIRFLOW__LOGGING__REMOTE_LOGGING=true
AIRFLOW__LOGGING__REMOTE_BASE_LOG_FOLDER=s3://${s3_bucket_name}/airflow-logs
AIRFLOW__LOGGING__REMOTE_LOG_CONN_ID=aws_default
_AIRFLOW_WWW_USER_USERNAME=admin
_AIRFLOW_WWW_USER_PASSWORD=${airflow_admin_password}
AWS_DEFAULT_REGION=${aws_region}
ENVEOF

chown ubuntu:ubuntu .env

# ── Ensure dag / plugin / log dirs exist ──────────────────────────────────────
mkdir -p airflow/dags airflow/plugins airflow/logs
chown -R ubuntu:ubuntu airflow/

# ── Build image and initialise DB ─────────────────────────────────────────────
sudo -u ubuntu docker compose build --no-cache
sudo -u ubuntu docker compose run --rm airflow-init

# ── Start services ────────────────────────────────────────────────────────────
sudo -u ubuntu docker compose up -d

echo "=== Bootstrap complete: $(date) ==="
echo "Airflow UI will be available at http://$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4):8080"
