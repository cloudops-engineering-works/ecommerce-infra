output "vpc_id" {
  description = "ID of the 3-tier VPC"
  value       = aws_vpc.this.id
}

output "vpc_cidr" {
  description = "Primary CIDR block of the VPC"
  value       = aws_vpc.this.cidr_block
}

output "public_subnet_ids" {
  description = "Ordered list of Tier 1 (Public) subnet IDs"
  value       = [for k in sort(keys(aws_subnet.public)) : aws_subnet.public[k].id]
}

output "app_subnet_ids" {
  description = "Ordered list of Tier 2 (Private App) subnet IDs"
  value       = [for k in sort(keys(aws_subnet.app)) : aws_subnet.app[k].id]
}

output "app_subnet_cidrs" {
  description = "List of Tier 2 (Private App) CIDR blocks"
  value       = [for k in sort(keys(aws_subnet.app)) : aws_subnet.app[k].cidr_block]
}

output "data_subnet_ids" {
  description = "Ordered list of Tier 3 (Private Data) subnet IDs"
  value       = [for k in sort(keys(aws_subnet.data)) : aws_subnet.data[k].id]
}

output "db_subnet_group_name" {
  description = "Name of the RDS DB Subnet Group spanning Tier 3 subnets"
  value       = aws_db_subnet_group.this.name
}

output "fck_nat_instance_id" {
  description = "EC2 instance ID of the fck-nat outbound NAT instance"
  value       = aws_instance.fck_nat.id
}
