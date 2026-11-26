module "network" {
  source = "./modules/network"

  name_prefix       = local.name_prefix
  vpc_cidr          = var.vpc_cidr
  az_count          = 2
  nat_instance_type = var.nat_instance_type
}

module "compute" {
  source = "./modules/compute"

  name_prefix                = local.name_prefix
  vpc_id                     = module.network.vpc_id
  public_subnet_ids          = module.network.public_subnet_ids
  app_subnet_ids             = module.network.app_subnet_ids
  alb_security_group_id      = aws_security_group.alb.id
  k8s_node_security_group_id = aws_security_group.k8s_node.id
  k8s_instance_type          = var.k8s_instance_type
  k8s_root_volume_size       = var.k8s_root_volume_size
  k8s_ingress_http_port      = var.k8s_ingress_http_port
  ssh_public_key             = var.ssh_public_key
  existing_key_name          = var.existing_key_name
}

module "database" {
  count  = var.create_rds ? 1 : 0
  source = "./modules/database"

  name_prefix           = local.name_prefix
  db_subnet_group_name  = module.network.db_subnet_group_name
  rds_security_group_id = aws_security_group.rds.id
  db_instance_class     = var.db_instance_class
  db_name               = var.db_name
  db_username           = var.db_username
  db_password           = var.db_password
}
