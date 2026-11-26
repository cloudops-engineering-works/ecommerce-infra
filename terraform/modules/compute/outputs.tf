output "k8s_node_iam_role_arn" {
  description = "ARN of the least-privilege IAM Role attached to the Tier 2 Kubernetes node"
  value       = aws_iam_role.k8s_node.arn
}

output "k8s_node_instance_profile_name" {
  description = "IAM Instance Profile name used to attach the role to the Tier 2 EC2 instance"
  value       = aws_iam_instance_profile.k8s_node.name
}

output "k8s_node_instance_id" {
  description = "EC2 instance ID of the Tier 2 Kubernetes node (used as SSM target for Ansible)"
  value       = aws_instance.k8s_node.id
}

output "k8s_node_private_ip" {
  description = "Private IPv4 address of the Tier 2 Kubernetes node"
  value       = aws_instance.k8s_node.private_ip
}

output "alb_dns_name" {
  description = "Public DNS name of the Tier 1 Application Load Balancer"
  value       = aws_lb.this.dns_name
}

output "alb_zone_id" {
  description = "Route 53 hosted zone ID of the Tier 1 ALB (for Alias DNS records)"
  value       = aws_lb.this.zone_id
}

output "alb_arn" {
  description = "ARN of the Tier 1 Application Load Balancer"
  value       = aws_lb.this.arn
}
