resource "aws_lb" "this" {
  name                       = "${var.name_prefix}-alb"
  internal                   = false
  load_balancer_type         = "application"
  security_groups            = [var.alb_security_group_id]
  subnets                    = var.public_subnet_ids
  drop_invalid_header_fields = true

  tags = {
    Name = "${var.name_prefix}-alb"
    Tier = "public"
  }
}

resource "aws_lb_target_group" "k8s_ingress" {
  name        = "${var.name_prefix}-k8s-tg"
  port        = var.k8s_ingress_http_port
  protocol    = "HTTP"
  vpc_id      = var.vpc_id
  target_type = "instance"

  health_check {
    enabled             = true
    path                = "/"
    port                = "traffic-port"
    protocol            = "HTTP"
    matcher             = "200-499"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }

  tags = {
    Name = "${var.name_prefix}-k8s-tg"
  }
}

resource "aws_lb_target_group_attachment" "k8s_node" {
  target_group_arn = aws_lb_target_group.k8s_ingress.arn
  target_id        = aws_instance.k8s_node.id
  port             = var.k8s_ingress_http_port
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.this.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.k8s_ingress.arn
  }
}
