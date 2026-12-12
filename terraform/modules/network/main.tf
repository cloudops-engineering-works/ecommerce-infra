locals {
  all_subnet_cidrs = concat(
    var.public_subnet_cidrs,
    var.private_app_subnet_cidrs,
    var.private_db_subnet_cidrs
  )
}





resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  lifecycle {
    precondition {
      condition = (
        length(distinct(local.all_subnet_cidrs)) ==
        length(local.all_subnet_cidrs)
      )

      error_message = "Duplicate subnet CIDR blocks are not allowed."
    }
  }

  tags = {
    Name        = "${var.project_name}-vpc"
    Environment = "production"
    Project     = var.project_name
    ManagedBy   = "Terraform"
  }
}

# Adopts the VPC's default security group and leaves it with no rules, so
# anything launched without an explicit group cannot send or receive traffic.
resource "aws_default_security_group" "default" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name        = "${var.project_name}-default-sg-locked"
    Environment = "production"
    Project     = var.project_name
    ManagedBy   = "Terraform"
  }
}


resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name        = "${var.project_name}-igw"
    Environment = "production"
    ManagedBy   = "Terraform"
  }
}





resource "aws_subnet" "public" {
  count = length(var.availability_zones)

  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet_cidrs[count.index]
  availability_zone       = var.availability_zones[count.index]
  map_public_ip_on_launch = false

  tags = {
    Name        = "${var.project_name}-public-${count.index + 1}"
    Environment = "production"
    Tier        = "public"
    ManagedBy   = "Terraform"
  }
}




resource "aws_subnet" "private_app" {
  count = length(var.availability_zones)

  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.private_app_subnet_cidrs[count.index]
  availability_zone       = var.availability_zones[count.index]
  map_public_ip_on_launch = false

  tags = {
    Name        = "${var.project_name}-private-app-${count.index + 1}"
    Environment = "production"
    Tier        = "private-app"
    ManagedBy   = "Terraform"
  }
}



resource "aws_subnet" "private_db" {
  count = length(var.availability_zones)

  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.private_db_subnet_cidrs[count.index]
  availability_zone       = var.availability_zones[count.index]
  map_public_ip_on_launch = false

  tags = {
    Name        = "${var.project_name}-private-db-${count.index + 1}"
    Environment = "production"
    Tier        = "private-db"
    ManagedBy   = "Terraform"
  }
}



resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = {
    Name        = "${var.project_name}-public-rt"
    Environment = "production"
    Tier        = "public"
    ManagedBy   = "Terraform"
  }
}




resource "aws_route_table_association" "public" {
  count = length(var.availability_zones)

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}




resource "aws_eip" "nat" {
  count  = var.enable_nat_gateway ? 1 : 0
  domain = "vpc"

  tags = {
    Name        = "${var.project_name}-nat-eip"
    Environment = "production"
    ManagedBy   = "Terraform"
  }
}





resource "aws_nat_gateway" "main" {
  count = var.enable_nat_gateway ? 1 : 0

  allocation_id = aws_eip.nat[count.index].id
  subnet_id     = aws_subnet.public[0].id

  tags = {
    Name        = "${var.project_name}-nat-gateway"
    Environment = "production"
    ManagedBy   = "Terraform"
  }

  depends_on = [
    aws_internet_gateway.main
  ]
}





resource "aws_route_table" "private_app" {
  count = length(var.availability_zones)

  vpc_id = aws_vpc.main.id

  tags = {
    Name        = "${var.project_name}-private-app-rt-${count.index + 1}"
    Environment = "production"
    Tier        = "private-app"
    ManagedBy   = "Terraform"
  }
}




resource "aws_route" "private_app_nat" {
  count = var.enable_nat_gateway ? length(var.availability_zones) : 0

  route_table_id         = aws_route_table.private_app[count.index].id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.main[0].id
}





resource "aws_route_table_association" "private_app" {
  count = length(var.availability_zones)

  subnet_id      = aws_subnet.private_app[count.index].id
  route_table_id = aws_route_table.private_app[count.index].id
}



# Private database route tables
resource "aws_route_table" "private_db" {
  count = length(var.availability_zones)

  vpc_id = aws_vpc.main.id

  tags = {
    Name        = "${var.project_name}-private-db-rt-${count.index + 1}"
    Environment = "production"
    Tier        = "private-db"
    ManagedBy   = "Terraform"
  }
}

# Associate each database subnet with its route table
resource "aws_route_table_association" "private_db" {
  count = length(var.availability_zones)

  subnet_id      = aws_subnet.private_db[count.index].id
  route_table_id = aws_route_table.private_db[count.index].id
}

# The self-managed database servers need outbound access to install Postgres
# and to reach SSM. Through the NAT gateway they can call out, but nothing on
# the internet can connect to them.
resource "aws_route" "private_db_nat" {
  count = (
    var.enable_nat_gateway && var.enable_database_internet_access
    ? length(var.availability_zones)
    : 0
  )

  route_table_id         = aws_route_table.private_db[count.index].id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.main[0].id
}

# Free gateway endpoint: traffic from the private subnets to S3 in this region
# (for example SSM agent updates) skips the NAT gateway, which charges for
# every GB it processes
resource "aws_vpc_endpoint" "s3" {
  vpc_id            = aws_vpc.main.id
  service_name      = "com.amazonaws.${var.aws_region}.s3"
  vpc_endpoint_type = "Gateway"

  route_table_ids = concat(
    aws_route_table.private_app[*].id,
    aws_route_table.private_db[*].id
  )

  tags = {
    Name        = "${var.project_name}-s3-endpoint"
    Environment = "production"
    ManagedBy   = "Terraform"
  }
}