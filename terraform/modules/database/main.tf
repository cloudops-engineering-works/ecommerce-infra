locals {
  common_tags = {
    Environment = "production"
    Project     = var.project_name
    ManagedBy   = "Terraform"
  }

  # Primary and replica in different AZs (the first two database subnets).
  # Ansible installs PostgreSQL and sets up streaming replication from the
  # primary to the replica; promoting the replica is a manual failover.
  servers = {
    primary = { subnet_index = 0 }
    replica = { subnet_index = 1 }
  }
}

resource "aws_instance" "postgres" {
  for_each = local.servers

  ami                  = var.ami_id
  instance_type        = var.instance_type
  key_name             = var.key_name
  iam_instance_profile = aws_iam_instance_profile.database.name

  subnet_id = var.private_db_subnet_ids[each.value.subnet_index]

  vpc_security_group_ids = [
    var.database_security_group_id
  ]

  associate_public_ip_address = false

  # PostgreSQL data lives on the root volume. For a short-lived demo that is
  # enough; a long-lived setup would put it on a separate EBS volume.
  root_block_device {
    volume_size           = var.volume_size
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  # A newer Ubuntu AMI must not replace a running database server
  lifecycle {
    ignore_changes = [ami]
  }

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-postgres-${each.key}"
    Role = "postgres-${each.key}"
  })
}

# IAM role for the database servers: SSM only, so Ansible can reach them
# without any open SSH port
resource "aws_iam_role" "database" {
  name = "${var.project_name}-database-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Principal = {
          Service = "ec2.amazonaws.com"
        }

        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-database-role"
  })
}

resource "aws_iam_role_policy_attachment" "database_ssm" {
  role       = aws_iam_role.database.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "database" {
  name = "${var.project_name}-database-profile"
  role = aws_iam_role.database.name
}
