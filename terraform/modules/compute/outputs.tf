output "control_plane_instance_ids" {
  description = "EC2 instance IDs of Kubernetes control-plane nodes"
  value       = aws_instance.control_plane[*].id
}

output "control_plane_private_ips" {
  description = "Private IP addresses of Kubernetes control-plane nodes"
  value       = aws_instance.control_plane[*].private_ip
}

output "worker_instance_ids" {
  description = "EC2 instance IDs of Kubernetes worker nodes"
  value       = aws_instance.worker[*].id
}

output "worker_private_ips" {
  description = "Private IP addresses of Kubernetes worker nodes"
  value       = aws_instance.worker[*].private_ip
}

output "kubernetes_nodes_iam_role_arn" {
  description = "IAM role ARN attached to Kubernetes EC2 instances"
  value       = aws_iam_role.kubernetes_nodes.arn
}

output "control_plane_availability_zones" {
  description = "Availability Zones of Kubernetes control-plane nodes"
  value       = aws_instance.control_plane[*].availability_zone
}

output "worker_availability_zones" {
  description = "Availability Zones of Kubernetes worker nodes"
  value       = aws_instance.worker[*].availability_zone
}
