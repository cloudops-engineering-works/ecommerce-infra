module "network" {
  source = "../../modules/network"

  project_name = "ecommerce"
  aws_region   = var.aws_region

  vpc_cidr = "10.0.0.0/16"

  # Three AZs, so each of the three control-plane nodes gets its own: losing
  # any one AZ still leaves two of three, a majority, and the cluster keeps working
  availability_zones = [
    "ap-south-1a",
    "ap-south-1b",
    "ap-south-1c"
  ]

  public_subnet_cidrs = [
    "10.0.1.0/24",
    "10.0.2.0/24",
    "10.0.3.0/24"
  ]

  private_app_subnet_cidrs = [
    "10.0.11.0/24",
    "10.0.12.0/24",
    "10.0.13.0/24"
  ]

  private_db_subnet_cidrs = [
    "10.0.21.0/24",
    "10.0.22.0/24",
    "10.0.23.0/24"
  ]

  enable_nat_gateway = true
}


module "security_groups" {
  source = "../../modules/security-groups"

  project_name      = "ecommerce"
  vpc_id            = module.network.vpc_id
  ingress_node_port = var.ingress_node_port
}





module "compute" {
  source = "../../modules/compute"

  project_name = "ecommerce"

  ami_id = var.kubernetes_ami_id

  private_app_subnet_ids = module.network.private_app_subnet_ids

  kubernetes_nodes_security_group_id = (
    module.security_groups.kubernetes_nodes_security_group_id
  )

  # One control-plane node and one worker in each AZ. Control-plane nodes run
  # no apps; the ALB sends traffic to the three workers
  control_plane_count = 3
  worker_count        = 3
}