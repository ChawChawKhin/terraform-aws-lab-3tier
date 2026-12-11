variable "vpc_id" {
  description = "ID of the lab VPC."
  type        = string
}

variable "public_subnet_id" {
  description = "ID of the public subnet."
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

variable "admin_cidr" {
  description = "Admin public IP in CIDR notation allowed for SSH, HTTP, and HTTPS."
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

variable "private_ip" {
  description = "Fixed private IP for the web instance."
  type        = string
  default     = "10.0.1.10"
}
