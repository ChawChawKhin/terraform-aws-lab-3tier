output "instance_id" {
  description = "EC2 instance ID of the web host."
  value       = aws_instance.web.id
}

output "public_ip" {
  description = "Elastic IP of the web host."
  value       = aws_eip.web.public_ip
}

output "private_ip" {
  description = "Fixed private IP of the web host."
  value       = aws_instance.web.private_ip
}

output "security_group_id" {
  description = "Security group ID of the web host."
  value       = aws_security_group.web.id
}
