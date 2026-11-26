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
