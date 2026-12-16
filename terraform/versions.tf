terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.5"
    }
  }

  # State stored in the dedicated Sanku_IoT_TF account (860004736252).
  # Create the bucket and DynamoDB table there once, then uncomment.
  backend "s3" {
    bucket         = "sanku-iot-tf-terraform-state"
    key            = "data-infra/terraform.tfstate"
    region         = "eu-west-1"
    dynamodb_table = "terraform-state-lock"
    encrypt        = true
    # Assume the state-account role so any identity can read/write state
    role_arn       = "arn:aws:iam::860004736252:role/TerraformStateRole"
  }
}

provider "aws" {
  region = var.aws_region

  # When deploying into a sub-account inside an AWS Organization,
  # set role_arn to a cross-account role (e.g. OrganizationAccountAccessRole)
  # that exists in the target sub-account and can be assumed by your
  # management/CI identity.
  dynamic "assume_role" {
    for_each = var.assume_role_arn != "" ? [1] : []
    content {
      role_arn     = var.assume_role_arn
      session_name = "terraform-${var.project}-${var.environment}"
    }
  }

  default_tags {
    tags = {
      Project     = var.project
      Environment = var.environment
      ManagedBy   = "terraform"
    }
  }
}
