output "bucket_name" { value = aws_s3_bucket.airflow_logs.bucket }
output "bucket_arn"  { value = aws_s3_bucket.airflow_logs.arn }
