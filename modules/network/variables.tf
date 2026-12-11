variable "vpc_cidr" {
  description = "Address range for the lab VPC."
  type        = string
}

variable "public_subnet_cidr" {
  description = "Address range for the public subnet holding the web tier."
  type        = string
}

variable "private_subnet_cidr" {
  description = "Address range for the private subnet holding app and db."
  type        = string
}

variable "private_zone_name" {
  description = "Private hosted zone name (replaces /etc/hosts)."
  type        = string
}
