resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  tags = merge(local.tags, {
    Name = "${var.name_prefix}-public-rt"
  })
}

resource "aws_route" "public_default" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this.id
}

resource "aws_route_table_association" "public" {
  for_each = aws_subnet.public

  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table" "app" {
  for_each = local.private_route_keys

  vpc_id = aws_vpc.this.id

  tags = merge(local.tags, {
    Name = "${var.name_prefix}-app-rt-${each.key}"
  })
}

resource "aws_route_table" "database" {
  for_each = local.private_route_keys

  vpc_id = aws_vpc.this.id

  tags = merge(local.tags, {
    Name = "${var.name_prefix}-db-rt-${each.key}"
  })
}

resource "aws_route" "app_default" {
  for_each = (
    var.nat_gateway_mode == "none"
    ? toset([])
    : local.private_route_keys
  )

  route_table_id         = aws_route_table.app[each.key].id
  destination_cidr_block = "0.0.0.0/0"

  nat_gateway_id = local.nat_gateway_ids[
    each.key == "shared" ? local.primary_az : each.key
  ]
}

resource "aws_route" "database_default" {
  for_each = (
    var.nat_gateway_mode == "none"
    ? toset([])
    : local.private_route_keys
  )

  route_table_id         = aws_route_table.database[each.key].id
  destination_cidr_block = "0.0.0.0/0"

  nat_gateway_id = local.nat_gateway_ids[
    each.key == "shared" ? local.primary_az : each.key
  ]
}

resource "aws_route_table_association" "app" {
  for_each = aws_subnet.app

  subnet_id = each.value.id

  route_table_id = aws_route_table.app[
    local.private_route_mapping[each.key]
  ].id
}

resource "aws_route_table_association" "database" {
  for_each = aws_subnet.database

  subnet_id = each.value.id

  route_table_id = aws_route_table.database[
    local.private_route_mapping[each.key]
  ].id
}
