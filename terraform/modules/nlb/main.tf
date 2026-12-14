resource "aws_lb" "this" {
  name               = var.name
  internal           = true
  load_balancer_type = "network"

  subnets         = var.subnet_ids
  security_groups = [var.security_group_id]

  enable_cross_zone_load_balancing = true
  enable_deletion_protection       = false

  tags = var.tags
}

resource "aws_lb_target_group" "this" {
  name        = "${var.name}-tg"
  vpc_id      = var.vpc_id
  port        = var.target_port
  protocol    = "TCP"
  target_type = "instance"

  preserve_client_ip = false

  deregistration_delay   = 30
  connection_termination = true

  health_check {
    enabled  = true
    protocol = var.health_check_protocol
    port     = tostring(var.health_check_port)

    path = (
      var.health_check_protocol == "HTTP"
      ? var.health_check_path
      : null
    )

    matcher = (
      var.health_check_protocol == "HTTP"
      ? "200"
      : null
    )

    interval            = 10
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }

  tags = var.tags
}

resource "aws_lb_listener" "this" {
  load_balancer_arn = aws_lb.this.arn
  port              = var.listener_port
  protocol          = "TCP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.this.arn
  }
}
