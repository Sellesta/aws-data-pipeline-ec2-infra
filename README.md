# Data Infrastructure — Airflow on AWS

Production-grade Apache Airflow stack running on a single EC2 instance with
CeleryExecutor, RDS PostgreSQL metadata store, and S3 remote logging.
Bundled with dbt for transformations and Great Expectations for data quality.

```
┌─────────────────────────────────────────────────────────────────────┐
│  GitHub Actions CI/CD                                                │
│  ┌──────────┐   PR merge   ┌──────────────────────────────────────┐ │
│  │  CI job  │─────────────▶│  Deploy job (SSH → scripts/deploy.sh)│ │
│  │ lint+test│              └──────────────────────────────────────┘ │
│  └──────────┘                                                        │
└─────────────────────────────────────────────────────────────────────┘
                              │
                    ┌─────────▼──────────┐
                    │   EC2 t3.large     │  ← Elastic IP
                    │                    │
                    │  ┌──────────────┐  │
                    │  │  Airflow     │  │  :8080 (Web UI)
                    │  │  Webserver   │  │
                    │  ├──────────────┤  │
                    │  │  Scheduler   │  │
                    │  ├──────────────┤  │
                    │  │  Celery      │  │  (scale: add more workers)
                    │  │  Worker(s)   │  │
                    │  ├──────────────┤  │
                    │  │  Redis       │  │  Celery broker
                    │  └──────────────┘  │
                    └──────┬──────┬──────┘
                           │      │
              ┌────────────┘      └────────────┐
              ▼                                ▼
   ┌──────────────────┐             ┌──────────────────┐
   │  RDS PostgreSQL  │             │   S3 Bucket      │
   │  (metadata DB)   │             │  (remote logs)   │
   └──────────────────┘             └──────────────────┘
```

## Repository layout

```
data-infra-poc/
├── .github/workflows/
│   ├── ci.yml            # PR: lint DAGs, pytest, dbt compile
│   └── deploy.yml        # main: SSH deploy to EC2
├── airflow/
│   ├── dags/
│   │   ├── example_pipeline.py   # ETL skeleton (HTTP → pandas → S3)
│   │   ├── dbt_run_dag.py        # dbt deps → compile → run → test
│   │   └── ge_validation_dag.py  # Great Expectations checkpoint runner
│   ├── plugins/                  # Custom Airflow plugins
│   └── tests/
│       └── test_dag_integrity.py # Import + convention tests
├── dbt/
│   ├── dbt_project.yml
│   ├── profiles.yml.example      # Copy to profiles.yml (git-ignored)
│   └── models/{staging,marts}/
├── great_expectations/
│   ├── great_expectations.yml
│   ├── checkpoints/example_checkpoint.yml
│   └── expectations/example.basic.json
├── terraform/
│   ├── main.tf / variables.tf / outputs.tf / versions.tf
│   ├── terraform.tfvars.example
│   └── modules/{networking,ec2,rds,s3}/
├── scripts/
│   ├── bootstrap.sh.tpl  # EC2 user_data (rendered by Terraform)
│   ├── deploy.sh         # Pull + rolling restart
│   └── init_airflow.sh   # One-time connections setup
├── Dockerfile
├── docker-compose.yml
├── .env.example
├── Makefile
└── requirements.txt
```

---

## Prerequisites

| Tool | Version |
|------|---------|
| Docker + Docker Compose plugin | >= 24 |
| Terraform | >= 1.6 |
| AWS CLI v2 | latest |
| Python | 3.11 |
| An AWS account with IAM programmatic access | — |
| An EC2 key pair (for SSH) | — |

---

## Quick start — local development

```bash
# 1. Clone
git clone https://github.com/your-org/data-infra-poc.git
cd data-infra-poc

# 2. Create .env
cp .env.example .env
# Generate a Fernet key and paste it into .env:
make fernet-key

# 3. Start (includes local Postgres)
make up-local

# 4. Open the UI
open http://localhost:8080   # user: airflow / pass: airflow
```

Stop everything: `make down`

---

## Deploying to AWS

### Step 1 — Generate a Fernet key

```bash
make fernet-key
# → copy the output, you'll need it in tfvars
```

### Step 2 — Configure Terraform variables

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars — fill in every placeholder
```

### Step 3 — Provision infrastructure

```bash
make tf-init
make tf-plan   # review what will be created
make tf-apply  # creates VPC, EC2, RDS, S3 (~5-8 min)
```

Terraform outputs the Airflow UI URL and SSH command when done.

### Step 4 — Wait for bootstrap to finish

The EC2 instance runs `scripts/bootstrap.sh.tpl` on first boot (~5-10 min).
Watch progress:

```bash
# SSH in (use the command from terraform output)
ssh -i ~/.ssh/your-key.pem ubuntu@<EC2_IP>
tail -f /var/log/bootstrap.log
```

### Step 5 — Access Airflow

```
http://<EC2_ELASTIC_IP>:8080
user: admin
pass: <airflow_admin_password from tfvars>
```

---

## GitHub Actions CI/CD

### Repository secrets to configure

| Secret | Description |
|--------|-------------|
| `AWS_ACCESS_KEY_ID` | IAM key in your management/CI account |
| `AWS_SECRET_ACCESS_KEY` | Paired secret |
| `AWS_REGION` | e.g. `us-east-1` |
| `PROD_DEPLOY_ROLE_ARN` | `arn:aws:iam::PROD_ACCOUNT:role/TerraformDeployRole` |
| `UAT_DEPLOY_ROLE_ARN` | `arn:aws:iam::UAT_ACCOUNT:role/TerraformDeployRole` |
| `EC2_HOST` | Elastic IP of the Airflow EC2 (prod) |
| `EC2_SSH_PRIVATE_KEY` | Full contents of your `.pem` file |

**Branch → environment mapping:**
- `main` → **prod** account (assume `PROD_DEPLOY_ROLE_ARN`)
- `release/*` → **uat** account (assume `UAT_DEPLOY_ROLE_ARN`)
- All branches → CI only (no deploy)

**Terraform per-environment:**
```bash
make tf-plan  ENV=dev
make tf-apply ENV=uat
make tf-apply ENV=prod
```

The **CI workflow** runs on every PR: flake8 → pytest → dbt parse.
The **Deploy workflow** runs on merge to `main`/`release/*`: assumes the sub-account role, SSH → `scripts/deploy.sh`.

---

## Adding a new DAG

1. Create `airflow/dags/my_dag.py` (follow the pattern in `example_pipeline.py`).
2. Make sure it has `tags` and a custom `owner` in `default_args`.
3. Open a PR — CI will catch import errors automatically.
4. Merge to `main` — the deploy workflow ships it to the EC2 instance.

---

## dbt

```bash
# Local (inside the webserver container)
make dbt-run      # dbt run --target dev
make dbt-test     # dbt test
make dbt-compile  # parse-only, no DB needed

# Profiles
cp dbt/profiles.yml.example dbt/profiles.yml
# Edit profiles.yml with your DB credentials
```

The Airflow `dbt_run` DAG targets whatever the `dbt_target` Airflow Variable is
set to (`dev` by default). Set it to `prod` via the UI or CLI:

```bash
docker compose exec airflow-webserver \
  airflow variables set dbt_target prod
```

---

## Great Expectations

```bash
make ge-check   # run example_checkpoint inside the container
```

Add more expectation suites under `great_expectations/expectations/` and
reference them in new checkpoints. The `ge_validation_dag` will pick them up
once you extend the DAG.

---

## Scaling Celery workers

To add more workers on the same instance:

```bash
docker compose up -d --scale airflow-worker=3
```

To add worker EC2 instances, export the same `.env` and run only the worker
service on the new host — it will connect to Redis and RDS via their addresses.

---

## Useful commands

```bash
make logs              # tail all container logs
make shell             # bash in the webserver container
make lint              # flake8 on DAGs
make test              # pytest DAG integrity tests
make fernet-key        # generate a new Fernet key
make tf-destroy        # tear down all AWS resources
```
