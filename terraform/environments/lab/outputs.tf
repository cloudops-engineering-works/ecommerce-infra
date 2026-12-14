output "aws_region" {
  description = "Configured AWS deployment region."
  value       = var.aws_region
}

output "name_prefix" {
  description = "Common infrastructure resource naming prefix."
  value       = local.name_prefix
}

output "common_tags" {
  description = "Common infrastructure resource tags."
  value       = local.common_tags
}

output "planned_network" {
  description = "Planned VPC, subnet and NAT Gateway configuration."

  value = {
    vpc_cidr           = var.vpc_cidr
    availability_zones = sort(tolist(var.availability_zones))
    nat_gateway_mode   = var.nat_gateway_mode
    public_subnets     = local.public_subnets
    app_subnets        = local.app_subnets
    database_subnets   = local.database_subnets
  }
}

output "planned_kubernetes_nodes" {
  description = "Planned Kubernetes node configuration."
  value       = local.kubernetes_nodes
}

output "planned_postgresql_nodes" {
  description = "Planned PostgreSQL node configuration."
  value       = local.postgresql_nodes
}

output "planned_service_ports" {
  description = "Planned infrastructure service ports."
  value       = local.service_ports
}

output "planned_infrastructure_summary" {
  description = "Summary of the planned HA infrastructure."

  value = {
    region             = var.aws_region
    availability_zones = length(var.availability_zones)
    total_subnets      = local.total_subnets
    kubernetes_nodes   = length(local.kubernetes_nodes)
    postgresql_nodes   = length(local.postgresql_nodes)
    total_nodes        = local.total_nodes
    total_storage_gib  = local.total_storage_gib
    nat_gateway_mode   = var.nat_gateway_mode
    ebs_volume_type    = local.ebs_volume_type
    ebs_encrypted      = local.ebs_encrypted
  }
}
