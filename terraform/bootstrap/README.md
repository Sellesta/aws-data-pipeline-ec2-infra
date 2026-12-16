# Terraform State Bootstrap

Run this **once** in the `Sanku_IoT_TF` account (860004736252) before anyone
runs `terraform init`. It creates the S3 bucket and DynamoDB table that store
Terraform state for all environments.

## Prerequisites

You need temporary credentials scoped to `Sanku_IoT_TF`. Ask the SMIS team
(Sanku_IOT_mgmt2 account) for access, then:

```bash
export AWS_PROFILE=sanku-iot-tf   # or set AWS_ACCESS_KEY_ID / SECRET
export AWS_DEFAULT_REGION=eu-west-1
```

## Run

```bash
cd terraform/bootstrap
terraform init
terraform apply
```

This creates:
- `sanku-iot-tf-terraform-state` S3 bucket (versioned, encrypted, private)
- `terraform-state-lock` DynamoDB table (pay-per-request)
- `TerraformStateRole` IAM role (trusted by Sanku_IOT_mgmt2 and CI/CD)

After apply, go back to the root module and uncomment the `backend "s3"` block
in `terraform/versions.tf`, then run `terraform init` to migrate state.
