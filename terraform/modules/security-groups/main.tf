locals {
  security_groups = {
    alb        = "Public application load balancer"
    api_nlb    = "Private Kubernetes API load balancer"
    kubernetes = "Kubernetes cluster nodes"
    db_nlb     = "Private PostgreSQL load balancer"
    postgresql = "PostgreSQL HA nodes"
  }
}

resource "aws_security_group" "this" {
  for_each = local.security_groups

  name_prefix = "${var.name_prefix}-${each.key}-"
  description = each.value
  vpc_id      = var.vpc_id

  tags = merge(var.tags, {
    Name      = "${var.name_prefix}-${each.key}-sg"
    Component = "Security"
  })

  lifecycle {
    create_before_destroy = true
  }
}
