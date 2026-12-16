output "public_ip"         { value = aws_eip.airflow.public_ip }
output "security_group_id" { value = aws_security_group.airflow.id }
output "instance_id"       { value = aws_instance.airflow.id }
