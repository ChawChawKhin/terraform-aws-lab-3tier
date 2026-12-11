provider "aws" {
  profile             = var.aws_profile
  region              = var.aws_region
  allowed_account_ids = [var.aws_account_id]

  default_tags {
    tags = {
      Project   = "lab-3tier"
      ManagedBy = "terraform"
    }
  }
}

data "aws_ami" "rocky9" {
  most_recent = true
  owners      = ["792107900819"] # Rocky Enterprise Software Foundation

  filter {
    name   = "name"
    values = ["Rocky-9-EC2-Base-9.*x86_64*"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

resource "tls_private_key" "lab" {
  algorithm = "ED25519"
}

resource "aws_key_pair" "lab" {
  key_name   = var.key_name
  public_key = tls_private_key.lab.public_key_openssh
}

resource "local_sensitive_file" "private_key" {
  content         = tls_private_key.lab.private_key_openssh
  filename        = "${path.module}/${var.key_name}.pem"
  file_permission = "0400"
}

module "network" {
  source = "./modules/network"

  vpc_cidr            = var.vpc_cidr
  public_subnet_cidr  = var.public_subnet_cidr
  private_subnet_cidr = var.private_subnet_cidr
  private_zone_name   = var.private_zone_name
}

module "web" {
  source = "./modules/web"

  vpc_id            = module.network.vpc_id
  public_subnet_id  = module.network.public_subnet_id
  private_zone_id   = module.network.private_zone_id
  private_zone_name = var.private_zone_name
  admin_cidr        = var.admin_cidr
  key_name          = aws_key_pair.lab.key_name
  instance_type     = var.instance_type
  ami_id            = data.aws_ami.rocky9.id
}

module "app_tier" {
  source = "./modules/app-tier"

  vpc_id                = module.network.vpc_id
  private_subnet_id     = module.network.private_subnet_id
  private_zone_id       = module.network.private_zone_id
  private_zone_name     = var.private_zone_name
  web_security_group_id = module.web.security_group_id
  key_name              = aws_key_pair.lab.key_name
  instance_type         = var.instance_type
  ami_id                = data.aws_ami.rocky9.id
}
