output "alb_dns_name" {
  description = "AWS DNS name of the ALB (the Cloudflare records point here)"
  value       = aws_lb.main.dns_name
}

output "alb_arn" {
  description = "ARN of the ALB"
  value       = aws_lb.main.arn
}

output "target_group_arn" {
  description = "ARN of the target group for the ingress NodePort"
  value       = aws_lb_target_group.ingress.arn
}

output "certificate_arn" {
  description = "ARN of the validated wildcard certificate"
  value       = aws_acm_certificate_validation.wildcard.certificate_arn
}

output "hostnames" {
  description = "Hostnames pointed at the ALB"
  value       = local.hostnames
}
