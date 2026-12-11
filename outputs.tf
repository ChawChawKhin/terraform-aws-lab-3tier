output "web_public_ip" {
  description = "Public Elastic IP of the web host."
  value       = module.web.public_ip
}

output "web_private_ip" {
  description = "Private IP of the web host."
  value       = module.web.private_ip
}

output "app_private_ip" {
  description = "Private IP of the app host."
  value       = module.app_tier.app_private_ip
}

output "db_private_ip" {
  description = "Private IP of the db host."
  value       = module.app_tier.db_private_ip
}

output "ssh_commands" {
  description = "SSH commands to connect to each lab host (default Rocky Linux user is rocky)."
  value = {
    web = "ssh -i ${var.key_name}.pem rocky@${module.web.public_ip}"
    app = "ssh -i ${var.key_name}.pem -J rocky@${module.web.public_ip} rocky@${module.app_tier.app_private_ip}"
    db  = "ssh -i ${var.key_name}.pem -J rocky@${module.web.public_ip} rocky@${module.app_tier.db_private_ip}"
  }
}
