resource "aws_instance" "node" {
  for_each = var.nodes

  ami           = var.ami_id
  instance_type = each.value.instance_type

  availability_zone = each.value.availability_zone
  subnet_id         = var.subnet_ids[each.value.availability_zone]
  private_ip        = each.value.private_ip

  associate_public_ip_address = false

  vpc_security_group_ids = var.security_group_ids

  iam_instance_profile = var.instance_profile_name
  key_name             = var.key_name

  monitoring    = false
  ebs_optimized = true

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
    instance_metadata_tags      = "disabled"
  }

  root_block_device {
    volume_type           = "gp3"
    volume_size           = each.value.root_disk_gib
    encrypted             = true
    delete_on_termination = true
    iops                  = 3000
    throughput            = 125
  }

  dynamic "credit_specification" {
    for_each = startswith(each.value.instance_type, "t3.") ? [1] : []

    content {
      cpu_credits = "standard"
    }
  }

  tags = merge(var.tags, {
    Name      = each.value.name
    Component = var.component
  })

  volume_tags = merge(var.tags, {
    Name      = "${each.value.name}-root"
    Component = var.component
  })
}
