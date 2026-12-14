output "vpc_id" {
  value = aws_vpc.this.id
}

output "vpc_cidr" {
  value = aws_vpc.this.cidr_block
}

output "public_subnet_ids" {
  value = {
    for az, subnet in aws_subnet.public :
    az => subnet.id
  }
}

output "app_subnet_ids" {
  value = {
    for az, subnet in aws_subnet.app :
    az => subnet.id
  }
}

output "database_subnet_ids" {
  value = {
    for az, subnet in aws_subnet.database :
    az => subnet.id
  }
}

output "internet_gateway_id" {
  value = aws_internet_gateway.this.id
}

output "nat_gateway_ids" {
  value = local.nat_gateway_ids
}

output "public_route_table_id" {
  value = aws_route_table.public.id
}

output "app_route_table_ids" {
  value = {
    for key, rt in aws_route_table.app :
    key => rt.id
  }
}

output "database_route_table_ids" {
  value = {
    for key, rt in aws_route_table.database :
    key => rt.id
  }
}

output "s3_endpoint_id" {
  value = aws_vpc_endpoint.s3.id
}

output "network_summary" {
  value = {
    vpc_cidr              = var.vpc_cidr
    availability_zones    = length(local.availability_zones)
    public_subnets        = length(aws_subnet.public)
    app_subnets           = length(aws_subnet.app)
    database_subnets      = length(aws_subnet.database)
    regional_nat_gateways = length(aws_nat_gateway.regional)
    zonal_nat_gateways    = length(aws_nat_gateway.zonal)
    elastic_ips           = length(aws_eip.nat)
    public_route_tables   = 1
    app_route_tables      = length(aws_route_table.app)
    database_route_tables = length(aws_route_table.database)
    s3_gateway_endpoints  = 1
  }
}
