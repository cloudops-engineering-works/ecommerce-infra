resource "aws_eip" "nat" {
  for_each = local.zonal_nat_subnets

  domain = "vpc"

  tags = merge(local.tags, {
    Name = "${var.name_prefix}-nat-eip-${each.key}"
  })

  depends_on = [aws_internet_gateway.this]
}

resource "aws_nat_gateway" "zonal" {
  for_each = local.zonal_nat_subnets

  allocation_id     = aws_eip.nat[each.key].id
  subnet_id         = aws_subnet.public[each.key].id
  connectivity_type = "public"

  tags = merge(local.tags, {
    Name = "${var.name_prefix}-nat-${each.key}"
  })

  depends_on = [aws_internet_gateway.this]
}

resource "aws_nat_gateway" "regional" {
  count = var.nat_gateway_mode == "regional" ? 1 : 0

  vpc_id            = aws_vpc.this.id
  availability_mode = "regional"
  connectivity_type = "public"

  tags = merge(local.tags, {
    Name = "${var.name_prefix}-regional-nat"
  })

  depends_on = [aws_internet_gateway.this]
}

locals {
  nat_gateway_ids = (
    var.nat_gateway_mode == "regional" ? {
      for az in local.availability_zones :
      az => aws_nat_gateway.regional[0].id
    } :
    var.nat_gateway_mode == "single" ? {
      for az in local.availability_zones :
      az => aws_nat_gateway.zonal[local.primary_az].id
      } : {
      for az, gateway in aws_nat_gateway.zonal :
      az => gateway.id
    }
  )
}
