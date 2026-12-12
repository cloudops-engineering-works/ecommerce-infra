locals {
  aws_region    = "eu-north-1"
  instance_type = "m7i-flex.large"
  name          = "ecommerce-stockholm-demo"
}

data "aws_ec2_instance_type_offerings" "demo" {
  location_type = "availability-zone"

  filter {
    name   = "instance-type"
    values = [local.instance_type]
  }
}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "free-tier-eligible"
    values = ["true"]
  }
}

resource "aws_key_pair" "ansible" {
  key_name   = local.name
  public_key = trimspace(var.ssh_public_key)
}

resource "aws_iam_role" "ssm" {
  name = "${local.name}-ssm"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.ssm.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "ssm" {
  name = local.name
  role = aws_iam_role.ssm.name
}

resource "aws_instance" "demo" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = local.instance_type
  subnet_id                   = aws_subnet.demo.id
  vpc_security_group_ids      = [aws_security_group.demo.id]
  associate_public_ip_address = true
  iam_instance_profile        = aws_iam_instance_profile.ssm.name
  key_name                    = aws_key_pair.ansible.key_name
  monitoring                  = false

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  root_block_device {
    volume_type           = "gp3"
    volume_size           = 50
    encrypted             = true
    delete_on_termination = true
  }

  tags = { Name = local.name }

  depends_on = [
    aws_iam_role_policy_attachment.ssm,
    aws_route_table_association.demo,
    aws_vpc_security_group_egress_rule.https,
  ]

  lifecycle {
    ignore_changes = [ami]

    precondition {
      condition     = var.free_plan_confirmed
      error_message = "Before planning, verify the Free plan and remaining credits in AWS Settings, then set free_plan_confirmed = true."
    }
  }
}
