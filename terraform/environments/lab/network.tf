module "vpc" {
  source = "../../modules/vpc"

  name_prefix      = local.name_prefix
  vpc_cidr         = var.vpc_cidr
  aws_region       = var.aws_region
  nat_gateway_mode = var.nat_gateway_mode

  public_subnets   = local.public_subnets
  app_subnets      = local.app_subnets
  database_subnets = local.database_subnets

  tags = local.common_tags

  depends_on = [terraform_data.safety_gate]
}
