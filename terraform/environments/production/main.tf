# Latest Ubuntu 24.04 LTS AMI published by Canonical. Canonical Kubernetes
# needs Ubuntu, and Ubuntu AMIs come with the SSM agent preinstalled.
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
}

locals {
  ami_id = coalesce(var.ami_id, data.aws_ami.ubuntu.id)
}

# Ansible connects with this key over SSH tunnelled through SSM: port 22 stays
# closed in every security group
resource "aws_key_pair" "ansible" {
  key_name   = "ecommerce-ansible"
  public_key = var.ssh_public_key

  tags = {
    Name        = "ecommerce-ansible"
    Environment = "production"
    ManagedBy   = "Terraform"
  }
}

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

  ami_id   = local.ami_id
  key_name = aws_key_pair.ansible.key_name

  private_app_subnet_ids = module.network.private_app_subnet_ids

  kubernetes_nodes_security_group_id = (
    module.security_groups.kubernetes_nodes_security_group_id
  )

  # One control-plane node and one worker in each AZ. Control-plane nodes run
  # no apps; the ALB sends traffic to the three workers
  control_plane_count = 3
  worker_count        = 3
}


# Self-managed PostgreSQL: primary and replica in the private database subnets
module "database" {
  source = "../../modules/database"

  project_name = "ecommerce"

  ami_id   = local.ami_id
  key_name = aws_key_pair.ansible.key_name

  private_db_subnet_ids      = module.network.private_db_subnet_ids
  database_security_group_id = module.security_groups.database_security_group_id
}


# Public entry point: ALB with HTTPS, wildcard certificate and Cloudflare DNS
module "alb" {
  source = "../../modules/alb"

  project_name = "ecommerce"

  vpc_id                = module.network.vpc_id
  public_subnet_ids     = module.network.public_subnet_ids
  alb_security_group_id = module.security_groups.alb_security_group_id

  worker_instance_ids = module.compute.worker_instance_ids
  ingress_node_port   = var.ingress_node_port

  domain_name        = var.domain_name
  subdomains         = var.subdomains
  cloudflare_proxied = var.cloudflare_proxied
}
