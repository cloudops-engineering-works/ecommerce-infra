data "aws_availability_zones" "available" {
  state = "available"

  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required"]
  }
}

locals {
  az_keys = [for i in range(var.az_count) : "az${i + 1}"]

  public_subnets = {
    for i, key in local.az_keys : key => {
      cidr     = cidrsubnet(var.vpc_cidr, 8, 1 + i)
      az_index = i
    }
  }

  app_subnets = {
    for i, key in local.az_keys : key => {
      cidr     = cidrsubnet(var.vpc_cidr, 8, 11 + i)
      az_index = i
    }
  }

  data_subnets = {
    for i, key in local.az_keys : key => {
      cidr     = cidrsubnet(var.vpc_cidr, 8, 21 + i)
      az_index = i
    }
  }
}

resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${var.name_prefix}-vpc"
  }
}

# Tier 1: Public / Edge Subnets (ALB + fck-nat)
resource "aws_subnet" "public" {
  for_each = local.public_subnets

  vpc_id                  = aws_vpc.this.id
  cidr_block              = each.value.cidr
  availability_zone       = data.aws_availability_zones.available.names[each.value.az_index]
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.name_prefix}-public-${each.key}"
    Tier = "public"
  }
}

# Tier 2: Private App Subnets (Kubernetes EC2 Node)
resource "aws_subnet" "app" {
  for_each = local.app_subnets

  vpc_id                  = aws_vpc.this.id
  cidr_block              = each.value.cidr
  availability_zone       = data.aws_availability_zones.available.names[each.value.az_index]
  map_public_ip_on_launch = false

  tags = {
    Name = "${var.name_prefix}-app-${each.key}"
    Tier = "private-app"
  }
}

# Tier 3: Private Data Subnets (RDS PostgreSQL)
resource "aws_subnet" "data" {
  for_each = local.data_subnets

  vpc_id                  = aws_vpc.this.id
  cidr_block              = each.value.cidr
  availability_zone       = data.aws_availability_zones.available.names[each.value.az_index]
  map_public_ip_on_launch = false

  tags = {
    Name = "${var.name_prefix}-data-${each.key}"
    Tier = "private-data"
  }
}

# RDS DB Subnet Group spans all Tier 3 subnets across AZs
resource "aws_db_subnet_group" "this" {
  name       = "${var.name_prefix}-db-subnet-group"
  subnet_ids = [for k in sort(keys(aws_subnet.data)) : aws_subnet.data[k].id]

  tags = {
    Name = "${var.name_prefix}-db-subnet-group"
  }
}
