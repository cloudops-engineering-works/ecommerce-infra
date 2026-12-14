locals {
  availability_zones = sort(keys(var.public_subnets))
  primary_az         = local.availability_zones[0]

  zonal_nat_subnets = (
    var.nat_gateway_mode == "per_az" ? var.public_subnets :
    var.nat_gateway_mode == "single" ? {
      (local.primary_az) = var.public_subnets[local.primary_az]
    } : {}
  )

  private_route_keys = (
    var.nat_gateway_mode == "per_az"
    ? toset(local.availability_zones)
    : toset(["shared"])
  )

  private_route_mapping = {
    for az in local.availability_zones :
    az => var.nat_gateway_mode == "per_az" ? az : "shared"
  }

  tags = merge(var.tags, {
    Component = "Networking"
  })
}
