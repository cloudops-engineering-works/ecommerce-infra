locals {
  common_tags = {
    Environment = "production"
    Project     = var.project_name
    ManagedBy   = "Terraform"
  }
}

# Kubernetes Control Plane Instances, one per subnet (and so one per AZ)
resource "aws_instance" "control_plane" {
  iam_instance_profile = aws_iam_instance_profile.kubernetes_nodes.name
  count                = var.control_plane_count

  ami           = var.ami_id
  instance_type = var.control_plane_instance_type
  key_name      = var.key_name

  subnet_id = var.private_app_subnet_ids[
    count.index % length(var.private_app_subnet_ids)
  ]

  vpc_security_group_ids = [
    var.kubernetes_nodes_security_group_id
  ]

  associate_public_ip_address = false

  root_block_device {
    volume_size           = 30
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  # A newer Ubuntu AMI must not replace a running node
  lifecycle {
    ignore_changes = [ami]
  }

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-control-plane-${count.index + 1}"
    Role = "control-plane"
  })
}

# Kubernetes Worker Instances
resource "aws_instance" "worker" {

  iam_instance_profile = aws_iam_instance_profile.kubernetes_nodes.name
  count                = var.worker_count

  ami           = var.ami_id
  instance_type = var.worker_instance_type
  key_name      = var.key_name

  subnet_id = var.private_app_subnet_ids[
    count.index % length(var.private_app_subnet_ids)
  ]

  vpc_security_group_ids = [
    var.kubernetes_nodes_security_group_id
  ]

  associate_public_ip_address = false

  root_block_device {
    volume_size           = 40
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  # A newer Ubuntu AMI must not replace a running node
  lifecycle {
    ignore_changes = [ami]
  }

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-worker-${count.index + 1}"
    Role = "worker"
  })
}




# IAM Role for Kubernetes EC2 Instances
resource "aws_iam_role" "kubernetes_nodes" {
  name = "${var.project_name}-kubernetes-nodes-role"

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

  tags = {
    Name        = "${var.project_name}-kubernetes-nodes-role"
    Environment = "production"
    Project     = var.project_name
    ManagedBy   = "Terraform"
  }
}

# Attach AWS Systems Manager Permissions
resource "aws_iam_role_policy_attachment" "ssm_managed_instance_core" {
  role = aws_iam_role.kubernetes_nodes.name

  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# EC2 Instance Profile
resource "aws_iam_instance_profile" "kubernetes_nodes" {
  name = "${var.project_name}-kubernetes-nodes-profile"
  role = aws_iam_role.kubernetes_nodes.name
}