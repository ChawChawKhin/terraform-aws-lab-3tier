resource "aws_security_group" "web" {
  name        = "lab-3tier-web-sg"
  description = "Allow SSH, HTTP, and HTTPS from admin CIDR"
  vpc_id      = var.vpc_id

  ingress {
    description = "SSH from admin"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.admin_cidr]
  }

  ingress {
    description = "HTTP from admin"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = [var.admin_cidr]
  }

  ingress {
    description = "HTTPS from admin"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.admin_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "lab-3tier-web-sg"
  }
}

resource "aws_instance" "web" {
  ami                    = var.ami_id
  instance_type          = var.instance_type
  subnet_id              = var.public_subnet_id
  private_ip             = var.private_ip
  vpc_security_group_ids = [aws_security_group.web.id]
  key_name               = var.key_name

  root_block_device {
    volume_size = 20
    volume_type = "gp3"
  }

  user_data = <<-EOF
    #!/bin/bash
    hostnamectl set-hostname web.${var.private_zone_name}
    timedatectl set-timezone Asia/Tokyo
  EOF

  tags = {
    Name = "web.${var.private_zone_name}"
  }
}

resource "aws_eip" "web" {
  domain   = "vpc"
  instance = aws_instance.web.id

  tags = {
    Name = "lab-3tier-web-eip"
  }
}

resource "aws_route53_record" "web" {
  zone_id = var.private_zone_id
  name    = "web.${var.private_zone_name}"
  type    = "A"
  ttl     = 300
  records = [aws_instance.web.private_ip]
}
