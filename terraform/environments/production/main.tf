module "network" {
  source = "../../modules/network"

  project_name = "ecommerce"

  vpc_cidr = "10.0.0.0/16"

  availability_zones = [
    "ap-south-1a",
    "ap-south-1b"
  ]

  public_subnet_cidrs = [
    "10.0.1.0/24",
    "10.0.2.0/24"
  ]

  private_app_subnet_cidrs = [
    "10.0.11.0/24",
    "10.0.12.0/24"
  ]

  private_db_subnet_cidrs = [
    "10.0.21.0/24",
    "10.0.22.0/24"
  ]

  enable_nat_gateway = true
}


module "security_groups" {
  source = "../../modules/security-groups"

  project_name = "ecommerce"
  vpc_id       = module.network.vpc_id
}





module "compute" {
  source = "../../modules/compute"

  project_name = "ecommerce"

  ami_id = var.kubernetes_ami_id

  private_app_subnet_ids = module.network.private_app_subnet_ids

  kubernetes_nodes_security_group_id = (
    module.security_groups.kubernetes_nodes_security_group_id
  )

  control_plane_count = 3
  worker_count        = 2
}