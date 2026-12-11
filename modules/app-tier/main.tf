resource "aws_security_group" "app" {
  name        = "lab-3tier-app-sg"
  description = "Allow SSH and port 8080 from web tier only"
  vpc_id      = var.vpc_id

  ingress {
    description     = "SSH from web tier"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [var.web_security_group_id]
  }

  ingress {
    description     = "App port 8080 from web tier"
    from_port       = 8080
    to_port         = 8080
    protocol        = "tcp"
    security_groups = [var.web_security_group_id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "lab-3tier-app-sg"
  }
}

resource "aws_security_group" "db" {
  name        = "lab-3tier-db-sg"
  description = "Allow SSH from web tier (bastion) and port 3306 from app tier only"
  vpc_id      = var.vpc_id

  ingress {
    description     = "SSH from web tier"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [var.web_security_group_id]
  }

  ingress {
    description     = "DB port 3306 from app tier"
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [aws_security_group.app.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "lab-3tier-db-sg"
  }
}

resource "aws_instance" "app" {
  ami                    = var.ami_id
  instance_type          = var.instance_type
  subnet_id              = var.private_subnet_id
  private_ip             = var.app_private_ip
  vpc_security_group_ids = [aws_security_group.app.id]
  key_name               = var.key_name

  root_block_device {
    volume_size = 20
    volume_type = "gp3"
  }

  user_data = <<-EOF
    #!/bin/bash
    hostnamectl set-hostname app.${var.private_zone_name}
    timedatectl set-timezone Asia/Tokyo
  EOF

  tags = {
    Name = "app.${var.private_zone_name}"
  }
}

resource "aws_instance" "db" {
  ami                    = var.ami_id
  instance_type          = var.instance_type
  subnet_id              = var.private_subnet_id
  private_ip             = var.db_private_ip
  vpc_security_group_ids = [aws_security_group.db.id]
  key_name               = var.key_name

  root_block_device {
    volume_size = 20
    volume_type = "gp3"
  }

  user_data = <<-EOF
    #!/bin/bash
    hostnamectl set-hostname db.${var.private_zone_name}
    timedatectl set-timezone Asia/Tokyo
  EOF

  tags = {
    Name = "db.${var.private_zone_name}"
  }
}

resource "aws_route53_record" "app" {
  zone_id = var.private_zone_id
  name    = "app.${var.private_zone_name}"
  type    = "A"
  ttl     = 300
  records = [aws_instance.app.private_ip]
}

resource "aws_route53_record" "db" {
  zone_id = var.private_zone_id
  name    = "db.${var.private_zone_name}"
  type    = "A"
  ttl     = 300
  records = [aws_instance.db.private_ip]
}
