resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${var.project}-vpc"
  }
}

# Public layer: load balancer and NAT gateway
resource "aws_subnet" "public" {
  count             = length(var.availability_zones)
  vpc_id            = aws_vpc.main.id
  cidr_block        = cidrsubnet(var.vpc_cidr, 8, 1 + count.index)
  availability_zone = var.availability_zones[count.index]

  tags = {
    Name = "${var.project}-public-${var.availability_zones[count.index]}"
    Tier = "public"
  }
}

# App layer: the K3s node, no public IP
resource "aws_subnet" "app" {
  count             = length(var.availability_zones)
  vpc_id            = aws_vpc.main.id
  cidr_block        = cidrsubnet(var.vpc_cidr, 8, 11 + count.index)
  availability_zone = var.availability_zones[count.index]

  tags = {
    Name = "${var.project}-app-${var.availability_zones[count.index]}"
    Tier = "app"
  }
}

# Data layer: RDS, no internet route in either direction
resource "aws_subnet" "data" {
  count             = length(var.availability_zones)
  vpc_id            = aws_vpc.main.id
  cidr_block        = cidrsubnet(var.vpc_cidr, 8, 21 + count.index)
  availability_zone = var.availability_zones[count.index]

  tags = {
    Name = "${var.project}-data-${var.availability_zones[count.index]}"
    Tier = "data"
  }
}
