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

output "control_plane_instance_ids" {
  description = "EC2 instance IDs of Kubernetes control-plane nodes"
  value       = module.compute.control_plane_instance_ids
}

output "worker_private_ips" {
  description = "Private IP addresses of Kubernetes worker nodes"
  value       = module.compute.worker_private_ips
}

output "worker_instance_ids" {
  description = "EC2 instance IDs of Kubernetes worker nodes"
  value       = module.compute.worker_instance_ids
}

output "postgres_private_ips" {
  description = "Private IP addresses of the PostgreSQL servers (primary, replica)"
  value       = module.database.private_ips
}

output "postgres_primary_private_ip" {
  description = "Private IP of the PostgreSQL primary: the backend's DB_HOST"
  value       = module.database.primary_private_ip
}

output "alb_dns_name" {
  description = "AWS DNS name of the ALB (the Cloudflare records point here)"
  value       = module.alb.alb_dns_name
}

output "site_urls" {
  description = "Public URLs pointed at the ALB"
  value       = [for hostname in module.alb.hostnames : "https://${hostname}"]
}

output "ansible_inventory_path" {
  description = "Ansible inventory written by Terraform"
  value       = abspath(local_file.ansible_inventory.filename)
}
