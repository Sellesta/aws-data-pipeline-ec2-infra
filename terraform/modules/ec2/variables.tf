variable "project"                 { type = string }
variable "environment"             { type = string }
variable "vpc_id"                  { type = string }
variable "public_subnet_id"        { type = string }
variable "key_name"                { type = string }
variable "instance_type"           { type = string }
variable "allowed_cidr_blocks"     { type = list(string) }
variable "s3_bucket_name"          { type = string }
variable "github_repo_url"         { type = string }
variable "rds_endpoint"            { type = string }
variable "db_username"             { type = string }
variable "db_password"             { type = string; sensitive = true }
variable "db_name"                 { type = string }
variable "airflow_fernet_key"      { type = string; sensitive = true }
variable "airflow_admin_password"  { type = string; sensitive = true }
variable "aws_region"              { type = string }
