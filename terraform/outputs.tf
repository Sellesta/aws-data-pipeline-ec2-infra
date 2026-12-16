output "airflow_ui_url" {
  description = "URL to reach the Airflow web UI"
  value       = "http://${module.ec2.public_ip}:8080"
}

output "ec2_public_ip" {
  description = "Elastic IP of the Airflow EC2 instance"
  value       = module.ec2.public_ip
}

output "ec2_ssh_command" {
  description = "SSH command to connect to the instance"
  value       = "ssh -i ~/.ssh/${var.key_name}.pem ubuntu@${module.ec2.public_ip}"
}

output "rds_endpoint" {
  description = "RDS PostgreSQL endpoint"
  value       = module.rds.endpoint
}

output "s3_log_bucket" {
  description = "S3 bucket used for Airflow remote logs"
  value       = module.s3.bucket_name
}
