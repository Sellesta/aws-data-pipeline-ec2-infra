variable "aws_region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "eu-west-1"
}

variable "assume_role_arn" {
  description = "ARN of the IAM role to assume in the target AWS sub-account. Leave empty to use the current credentials' account (local dev or management account)."
  type        = string
  default     = ""
}

variable "project" {
  description = "Project name used for resource naming and tagging"
  type        = string
  default     = "data-infra"
}

variable "environment" {
  description = "Deployment environment (dev / staging / prod)"
  type        = string
  default     = "prod"
}

# ── EC2 ───────────────────────────────────────────────────────────────────────
variable "instance_type" {
  description = "EC2 instance type for the Airflow host"
  type        = string
  default     = "t3.large"
}

variable "key_name" {
  description = "Name of an existing EC2 key pair for SSH access"
  type        = string
}

variable "allowed_cidr_blocks" {
  description = "CIDR blocks allowed to reach the Airflow UI (port 8080) and SSH (port 22)"
  type        = list(string)
  default     = ["0.0.0.0/0"] # Restrict to your IP in production
}

variable "github_repo_url" {
  description = "HTTPS URL of this repository, used by the bootstrap script"
  type        = string
}

# ── RDS ───────────────────────────────────────────────────────────────────────
variable "db_instance_class" {
  description = "RDS instance class"
  type        = string
  default     = "db.t3.medium"
}

variable "db_name" {
  description = "Name of the Airflow metadata database"
  type        = string
  default     = "airflow"
}

variable "db_username" {
  description = "Master username for the RDS instance"
  type        = string
  default     = "airflow"
}

variable "db_password" {
  description = "Master password for the RDS instance (use a secrets manager in real environments)"
  type        = string
  sensitive   = true
}

# ── Airflow ───────────────────────────────────────────────────────────────────
variable "airflow_admin_password" {
  description = "Password for the default Airflow admin user"
  type        = string
  sensitive   = true
}

variable "airflow_fernet_key" {
  description = "Fernet key for Airflow connection encryption (generate with: make fernet-key)"
  type        = string
  sensitive   = true
}
