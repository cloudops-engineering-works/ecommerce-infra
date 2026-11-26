output "vpc_id" {
  description = "ID of the provisioned 3-tier VPC"
  value       = module.network.vpc_id
}

output "db_subnet_group_name" {
  description = "RDS DB Subnet Group name spanning Tier 3 subnets"
  value       = module.network.db_subnet_group_name
}

output "fck_nat_instance_id" {
  description = "Instance ID of the fck-nat outbound NAT instance"
  value       = module.network.fck_nat_instance_id
}

output "alb_security_group_id" {
  description = "Security Group ID attached to the Tier 1 ALB"
  value       = aws_security_group.alb.id
}

output "k8s_node_security_group_id" {
  description = "Security Group ID attached to the Tier 2 Kubernetes node"
  value       = aws_security_group.k8s_node.id
}

output "rds_security_group_id" {
  description = "Security Group ID attached to Tier 3 RDS PostgreSQL"
  value       = aws_security_group.rds.id
}

output "ecr_repository_urls" {
  description = "Map of ECR repository names to their registry URLs"
  value       = { for k, repo in aws_ecr_repository.apps : k => repo.repository_url }
}

output "k8s_node_iam_role_arn" {
  description = "ARN of the IAM Role attached to the Tier 2 Kubernetes node"
  value       = module.compute.k8s_node_iam_role_arn
}

output "k8s_node_instance_id" {
  description = "EC2 instance ID of the private Tier 2 Kubernetes node (SSM target)"
  value       = module.compute.k8s_node_instance_id
}

output "k8s_node_private_ip" {
  description = "Private IPv4 address of the Tier 2 Kubernetes node"
  value       = module.compute.k8s_node_private_ip
}

output "alb_dns_name" {
  description = "Public DNS endpoint of the Tier 1 Application Load Balancer"
  value       = module.compute.alb_dns_name
}

output "rds_address" {
  description = "Private DNS hostname of Tier 3 RDS PostgreSQL (empty when create_rds = false)"
  value       = try(module.database[0].db_address, "")
}

output "rds_endpoint" {
  description = "Full host:port endpoint of Tier 3 RDS PostgreSQL"
  value       = try(module.database[0].db_endpoint, "")
}

output "ansible_inventory_path" {
  description = "Path to the auto-generated Ansible inventory file"
  value       = local_file.ansible_inventory.filename
}
