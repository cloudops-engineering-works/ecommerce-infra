output "alb_security_group_id" {
  description = "Security group ID for the public Application Load Balancer"
  value       = aws_security_group.alb.id
}

output "kubernetes_nodes_security_group_id" {
  description = "Security group ID shared by Kubernetes nodes"
  value       = aws_security_group.kubernetes_nodes.id
}

output "database_security_group_id" {
  description = "Security group ID shared by the PostgreSQL servers"
  value       = aws_security_group.database.id
}
