resource "aws_lb_target_group_attachment" "this" {
  for_each = var.instance_ids

  target_group_arn = aws_lb_target_group.this.arn
  target_id        = each.value
  port             = var.target_port
}
