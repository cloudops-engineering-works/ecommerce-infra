module "network" {
  source = "./modules/network"

  name_prefix       = local.name_prefix
  vpc_cidr          = var.vpc_cidr
  az_count          = 2
  nat_instance_type = var.nat_instance_type
}

module "compute" {
  source = "./modules/compute"

  name_prefix = local.name_prefix
}
