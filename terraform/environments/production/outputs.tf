output "vpc_id" {
  description = "ID of the production VPC"
  value       = module.network.vpc_id
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = module.network.public_subnet_ids
}

output "private_app_subnet_ids" {
  description = "IDs of the private application subnets"
  value       = module.network.private_app_subnet_ids
}

output "private_db_subnet_ids" {
  description = "IDs of the private database subnets"
  value       = module.network.private_db_subnet_ids
}

output "control_plane_private_ips" {
  description = "Private IP addresses of Kubernetes control-plane nodes"
  value       = module.compute.control_plane_private_ips
}

output "worker_private_ips" {
  description = "Private IP addresses of Kubernetes worker nodes"
  value       = module.compute.worker_private_ips
}