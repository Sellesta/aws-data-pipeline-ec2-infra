# ── sanku_IoT_QA sub-account (064142670708) ───────────────────────────────────
# QA / quality-assurance environment. Workloads transition here from dev
# before being promoted to prod.
aws_region      = "eu-west-1"
project         = "data-infra"
environment     = "qa"

assume_role_arn = "arn:aws:iam::064142670708:role/TerraformDeployRole"

# EC2
instance_type       = "t3.large"
key_name            = "your-key-pair-name"
allowed_cidr_blocks = ["YOUR_IP/32"]
github_repo_url     = "https://github.com/your-org/data-infra-poc.git"

# RDS
db_instance_class = "db.t3.medium"
db_name           = "airflow"
db_username       = "airflow"
db_password       = "CHANGE_ME_qa_password!"

# Airflow
airflow_admin_password = "CHANGE_ME_qa_admin!"
airflow_fernet_key     = "GENERATE_WITH_make_fernet-key"
