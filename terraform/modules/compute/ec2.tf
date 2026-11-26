# Official Canonical Ubuntu 24.04 LTS (Noble) amd64 AMI (Owner: 099720109477)
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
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

resource "aws_key_pair" "k8s_node" {
  count = var.ssh_public_key != "" ? 1 : 0

  key_name   = "${var.name_prefix}-k8s-key"
  public_key = var.ssh_public_key

  tags = {
    Name = "${var.name_prefix}-k8s-key"
  }
}

locals {
  resolved_key_name = var.ssh_public_key != "" ? aws_key_pair.k8s_node[0].key_name : (
    var.existing_key_name != "" ? var.existing_key_name : null
  )
}

resource "aws_instance" "k8s_node" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.k8s_instance_type
  subnet_id                   = var.app_subnet_ids[0]
  vpc_security_group_ids      = [var.k8s_node_security_group_id]
  iam_instance_profile        = aws_iam_instance_profile.k8s_node.name
  key_name                    = local.resolved_key_name
  associate_public_ip_address = false

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.k8s_root_volume_size
    encrypted             = true
    delete_on_termination = true
  }

  tags = {
    Name = "${var.name_prefix}-k8s-node-1"
    Tier = "private-app"
    Role = "kubernetes"
  }

  lifecycle {
    ignore_changes = [ami]
  }
}
