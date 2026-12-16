# ── sanku_IoT_prod sub-account (544842717012) ─────────────────────────────────
aws_region      = "eu-west-1"
project         = "data-infra"
environment     = "prod"

assume_role_arn = "arn:aws:iam::544842717012:role/TerraformDeployRole"

# EC2
instance_type       = "t3.xlarge"
key_name            = "your-key-pair-name"
allowed_cidr_blocks = ["YOUR_IP/32"]
github_repo_url     = "https://github.com/your-org/data-infra-poc.git"

# RDS — larger for production
db_instance_class = "db.t3.large"
db_name           = "airflow"
db_username       = "airflow"
db_password       = "CHANGE_ME_prod_password!"

# Airflow
airflow_admin_password = "CHANGE_ME_prod_admin!"
airflow_fernet_key     = "GENERATE_WITH_make_fernet-key"
