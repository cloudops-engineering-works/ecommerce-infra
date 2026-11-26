output "k8s_node_iam_role_arn" {
  description = "ARN of the least-privilege IAM Role attached to the Tier 2 Kubernetes node"
  value       = aws_iam_role.k8s_node.arn
}

output "k8s_node_instance_profile_name" {
  description = "IAM Instance Profile name used to attach the role to the Tier 2 EC2 instance"
  value       = aws_iam_instance_profile.k8s_node.name
}
