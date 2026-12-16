# ── Sanku_IoT_Dev sub-account (170062590597) ──────────────────────────────────
# Currently acting as the live environment until prod is stood up.
aws_region      = "eu-west-1"
project         = "data-infra"
environment     = "dev"

# Role in Sanku_IoT_Dev trusted by Sanku_IOT_mgmt2 (IAM account) or CI identity.
assume_role_arn = "arn:aws:iam::170062590597:role/TerraformDeployRole"

# EC2
instance_type       = "t3.medium"
key_name            = "your-key-pair-name"
allowed_cidr_blocks = ["YOUR_IP/32"]
github_repo_url     = "https://github.com/your-org/data-infra-poc.git"

# RDS
db_instance_class = "db.t3.small"
db_name           = "airflow"
db_username       = "airflow"
db_password       = "CHANGE_ME_dev_password!"

# Airflow
airflow_admin_password = "CHANGE_ME_dev_admin!"
airflow_fernet_key     = "GENERATE_WITH_make_fernet-key"
