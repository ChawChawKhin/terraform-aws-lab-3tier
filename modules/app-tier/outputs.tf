output "app_instance_id" {
  description = "EC2 instance ID of the app host."
  value       = aws_instance.app.id
}

output "app_private_ip" {
  description = "Fixed private IP of the app host."
  value       = aws_instance.app.private_ip
}

output "app_security_group_id" {
  description = "Security group ID of the app host."
  value       = aws_security_group.app.id
}

output "db_instance_id" {
  description = "EC2 instance ID of the db host."
  value       = aws_instance.db.id
}

output "db_private_ip" {
  description = "Fixed private IP of the db host."
  value       = aws_instance.db.private_ip
}

output "db_security_group_id" {
  description = "Security group ID of the db host."
  value       = aws_security_group.db.id
}
