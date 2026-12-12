locals {
  common_tags = {
    Environment = "production"
    Project     = var.project_name
    ManagedBy   = "Terraform"
  }

  hostnames = [for subdomain in var.subdomains : "${subdomain}.${var.domain_name}"]
}

# ---------------------------------------------------------------------------
# Certificate: a free ACM wildcard certificate for *.<domain>, so Cloudflare
# can connect to the ALB over HTTPS in "Full (strict)" mode. Hostnames are
# first-level (shop.<domain>), which Cloudflare's free certificate also covers.
# ---------------------------------------------------------------------------

data "cloudflare_zone" "this" {
  filter = {
    name = var.domain_name
  }
}

resource "aws_acm_certificate" "wildcard" {
  domain_name       = "*.${var.domain_name}"
  validation_method = "DNS"

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-wildcard"
  })

  lifecycle {
    create_before_destroy = true
  }
}

locals {
  # ACM asks for a CNAME record to prove the domain is yours. Keyed by domain
  # name, which is known at plan time (the record name is only known once the
  # certificate exists, and for_each keys must be known in advance).
  acm_validation_records = {
    for option in aws_acm_certificate.wildcard.domain_validation_options :
    option.domain_name => {
      name  = option.resource_record_name
      type  = option.resource_record_type
      value = option.resource_record_value
    }
  }
}

resource "cloudflare_dns_record" "acm_validation" {
  for_each = local.acm_validation_records

  zone_id = data.cloudflare_zone.this.id
  name    = trimsuffix(each.value.name, ".")
  type    = each.value.type
  content = trimsuffix(each.value.value, ".")
  ttl     = 60
  proxied = false # validation records must be plain DNS
  comment = "ACM validation for *.${var.domain_name} (Terraform)"
}

# Waits until ACM has seen the record and issued the certificate
resource "aws_acm_certificate_validation" "wildcard" {
  certificate_arn = aws_acm_certificate.wildcard.arn

  depends_on = [cloudflare_dns_record.acm_validation]
}

# ---------------------------------------------------------------------------
# Application Load Balancer: public, in all three public subnets, forwarding
# every request to the ingress controller's NodePort on the workers
# ---------------------------------------------------------------------------

resource "aws_lb" "main" {
  name               = "${var.project_name}-alb"
  internal           = false
  load_balancer_type = "application"

  security_groups = [var.alb_security_group_id]
  subnets         = var.public_subnet_ids

  drop_invalid_header_fields = true

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-alb"
  })
}

resource "aws_lb_target_group" "ingress" {
  name        = "${var.project_name}-ingress"
  port        = var.ingress_node_port
  protocol    = "HTTP"
  vpc_id      = var.vpc_id
  target_type = "instance"

  # Shorter than the 300 s default, so rollouts don't wait long on old targets
  deregistration_delay = 30

  # Any HTTP answer from the ingress controller means the node can take
  # traffic: it returns 404 for a request without a known hostname
  health_check {
    protocol            = "HTTP"
    port                = "traffic-port"
    path                = var.health_check_path
    matcher             = var.health_check_matcher
    interval            = 15
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-ingress"
  })
}

resource "aws_lb_target_group_attachment" "workers" {
  count = length(var.worker_instance_ids)

  target_group_arn = aws_lb_target_group.ingress.arn
  target_id        = var.worker_instance_ids[count.index]
  port             = var.ingress_node_port
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.main.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type = "redirect"

    redirect {
      port        = "443"
      protocol    = "HTTPS"
      status_code = "HTTP_301"
    }
  }

  tags = local.common_tags
}

resource "aws_lb_listener" "https" {
  load_balancer_arn = aws_lb.main.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  certificate_arn   = aws_acm_certificate_validation.wildcard.certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.ingress.arn
  }

  tags = local.common_tags
}

# ---------------------------------------------------------------------------
# DNS: one Cloudflare record per hostname, pointing at the ALB. Proxied, so
# visitors connect to Cloudflare, which connects on to the ALB over HTTPS.
# ---------------------------------------------------------------------------

resource "cloudflare_dns_record" "hostnames" {
  for_each = toset(local.hostnames)

  zone_id = data.cloudflare_zone.this.id
  name    = each.value
  type    = "CNAME"
  content = aws_lb.main.dns_name
  ttl     = 1 # automatic; required for proxied records
  proxied = var.cloudflare_proxied
  comment = "${var.project_name} ALB (Terraform)"
}
