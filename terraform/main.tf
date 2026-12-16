module "networking" {
  source      = "./modules/networking"
  project     = var.project
  environment = var.environment
  aws_region  = var.aws_region
}

module "s3" {
  source      = "./modules/s3"
  project     = var.project
  environment = var.environment
}

module "rds" {
  source                = "./modules/rds"
  project               = var.project
  environment           = var.environment
  vpc_id                = module.networking.vpc_id
  private_subnet_ids    = module.networking.private_subnet_ids
  ec2_security_group_id = module.ec2.security_group_id
  db_instance_class     = var.db_instance_class
  db_name               = var.db_name
  db_username           = var.db_username
  db_password           = var.db_password
}

module "ec2" {
  source                 = "./modules/ec2"
  project                = var.project
  environment            = var.environment
  vpc_id                 = module.networking.vpc_id
  public_subnet_id       = module.networking.public_subnet_ids[0]
  key_name               = var.key_name
  instance_type          = var.instance_type
  allowed_cidr_blocks    = var.allowed_cidr_blocks
  s3_bucket_name         = module.s3.bucket_name
  github_repo_url        = var.github_repo_url
  rds_endpoint           = module.rds.endpoint
  db_username            = var.db_username
  db_password            = var.db_password
  db_name                = var.db_name
  airflow_fernet_key     = var.airflow_fernet_key
  airflow_admin_password = var.airflow_admin_password
  aws_region             = var.aws_region
}
