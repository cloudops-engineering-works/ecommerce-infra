output "dns_name" {
  value = aws_lb.this.dns_name
}

output "arn" {
  value = aws_lb.this.arn
}

output "target_group_arn" {
  value = aws_lb_target_group.this.arn
}

output "zone_id" {
  value = aws_lb.this.zone_id
}

output "summary" {
  value = {
    internal           = aws_lb.this.internal
    type               = aws_lb.this.load_balancer_type
    listener_port      = var.listener_port
    target_port        = var.target_port
    registered_targets = length(aws_lb_target_group_attachment.this)
    subnet_count       = length(var.subnet_ids)
  }
}
