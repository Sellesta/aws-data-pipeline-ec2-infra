locals {
  name_prefix = "${var.project}-${var.environment}"
}

# ── Latest Ubuntu 22.04 LTS AMI ───────────────────────────────────────────────
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# ── Security group ────────────────────────────────────────────────────────────
resource "aws_security_group" "airflow" {
  name        = "${local.name_prefix}-ec2-sg"
  description = "Airflow webserver, SSH"
  vpc_id      = var.vpc_id

  ingress {
    description = "Airflow UI"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = var.allowed_cidr_blocks
  }

  ingress {
    description = "Celery Flower"
    from_port   = 5555
    to_port     = 5555
    protocol    = "tcp"
    cidr_blocks = var.allowed_cidr_blocks
  }

  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = var.allowed_cidr_blocks
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${local.name_prefix}-ec2-sg" }
}

# ── IAM: allow EC2 to read/write the log S3 bucket ───────────────────────────
resource "aws_iam_role" "airflow_ec2" {
  name = "${local.name_prefix}-ec2-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy" "airflow_s3" {
  name = "${local.name_prefix}-s3-logs-policy"
  role = aws_iam_role.airflow_ec2.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject", "s3:ListBucket"]
        Resource = [
          "arn:aws:s3:::${var.s3_bucket_name}",
          "arn:aws:s3:::${var.s3_bucket_name}/*"
        ]
      }
    ]
  })
}

resource "aws_iam_instance_profile" "airflow_ec2" {
  name = "${local.name_prefix}-ec2-profile"
  role = aws_iam_role.airflow_ec2.name
}

# ── EC2 instance ──────────────────────────────────────────────────────────────
resource "aws_instance" "airflow" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  key_name               = var.key_name
  subnet_id              = var.public_subnet_id
  vpc_security_group_ids = [aws_security_group.airflow.id]
  iam_instance_profile   = aws_iam_instance_profile.airflow_ec2.name

  root_block_device {
    volume_type           = "gp3"
    volume_size           = 30
    delete_on_termination = true
    encrypted             = true
  }

  user_data = templatefile("${path.module}/../../scripts/bootstrap.sh.tpl", {
    github_repo_url        = var.github_repo_url
    rds_endpoint           = var.rds_endpoint
    db_username            = var.db_username
    db_password            = var.db_password
    db_name                = var.db_name
    s3_bucket_name         = var.s3_bucket_name
    airflow_fernet_key     = var.airflow_fernet_key
    airflow_admin_password = var.airflow_admin_password
    aws_region             = var.aws_region
  })

  tags = { Name = "${local.name_prefix}-airflow" }
}

# ── Elastic IP (stable public address) ───────────────────────────────────────
resource "aws_eip" "airflow" {
  instance = aws_instance.airflow.id
  domain   = "vpc"
  tags     = { Name = "${local.name_prefix}-eip" }
}
