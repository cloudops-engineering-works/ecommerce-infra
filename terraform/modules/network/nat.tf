# Official fck-nat Amazon Linux 2023 ARM64 AMI (Owner: 568608671756)
data "aws_ami" "fck_nat" {
  most_recent = true
  owners      = ["568608671756"]

  filter {
    name   = "name"
    values = ["fck-nat-al2023-*"]
  }

  filter {
    name   = "architecture"
    values = ["arm64"]
  }

  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }
}

resource "aws_security_group" "fck_nat" {
  name        = "${var.name_prefix}-fck-nat-sg"
  description = "Allows outbound NAT forwarding exclusively from Tier 2 private app subnets"
  vpc_id      = aws_vpc.this.id

  tags = {
    Name = "${var.name_prefix}-fck-nat-sg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "fck_nat_from_app" {
  for_each = local.app_subnets

  security_group_id = aws_security_group.fck_nat.id
  description       = "Forward outbound traffic from Tier 2 subnet (${each.key})"
  cidr_ipv4         = each.value.cidr
  ip_protocol       = "-1"
}

resource "aws_vpc_security_group_egress_rule" "fck_nat_to_internet" {
  security_group_id = aws_security_group.fck_nat.id
  description       = "Allow all outbound internet traffic"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_instance" "fck_nat" {
  ami                         = data.aws_ami.fck_nat.id
  instance_type               = var.nat_instance_type
  subnet_id                   = aws_subnet.public["az1"].id
  vpc_security_group_ids      = [aws_security_group.fck_nat.id]
  associate_public_ip_address = true
  source_dest_check           = false

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 8
    encrypted   = true
  }

  tags = {
    Name = "${var.name_prefix}-fck-nat"
    Tier = "public"
  }
}
