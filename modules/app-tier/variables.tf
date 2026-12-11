variable "vpc_id" {
  description = "ID of the lab VPC."
  type        = string
}

variable "private_subnet_id" {
  description = "ID of the private subnet."
  type        = string
}

variable "private_zone_id" {
  description = "ID of the Route 53 private hosted zone."
  type        = string
}

variable "private_zone_name" {
  description = "Domain name of the private hosted zone."
  type        = string
}

variable "web_security_group_id" {
  description = "Security group ID of the web tier."
  type        = string
}

variable "key_name" {
  description = "EC2 key pair name."
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type."
  type        = string
}

variable "ami_id" {
  description = "Rocky Linux 9 AMI ID."
  type        = string
}

variable "app_private_ip" {
  description = "Fixed private IP for the app instance."
  type        = string
  default     = "10.0.2.10"
}

variable "db_private_ip" {
  description = "Fixed private IP for the db instance."
  type        = string
  default     = "10.0.2.20"
}
