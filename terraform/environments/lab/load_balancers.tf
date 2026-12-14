module "alb" {
  source = "../../modules/alb"

  name   = "${local.name_prefix}-alb"
  vpc_id = module.vpc.vpc_id

  subnet_ids = values(module.vpc.public_subnet_ids)

  security_group_id = module.security_groups.security_group_ids["alb"]

  instance_ids = module.kubernetes.instance_ids

  listener_port = 80
  target_port   = local.service_ports.traefik_nodeport

  tags = local.common_tags

  depends_on = [terraform_data.safety_gate]
}

module "api_nlb" {
  source = "../../modules/nlb"

  name   = "${local.name_prefix}-api"
  vpc_id = module.vpc.vpc_id

  subnet_ids = values(module.vpc.app_subnet_ids)

  security_group_id = module.security_groups.security_group_ids["api_nlb"]

  instance_ids = module.kubernetes.instance_ids

  listener_port = local.service_ports.kubernetes_api
  target_port   = local.service_ports.kubernetes_api

  health_check_protocol = "TCP"
  health_check_port     = local.service_ports.kubernetes_api

  tags = local.common_tags

  depends_on = [terraform_data.safety_gate]
}

module "db_nlb" {
  source = "../../modules/nlb"

  name   = "${local.name_prefix}-db"
  vpc_id = module.vpc.vpc_id

  subnet_ids = values(module.vpc.database_subnet_ids)

  security_group_id = module.security_groups.security_group_ids["db_nlb"]

  instance_ids = module.postgresql.instance_ids

  listener_port = local.service_ports.postgresql
  target_port   = local.service_ports.postgresql

  health_check_protocol = "HTTP"
  health_check_port     = local.service_ports.patroni_api
  health_check_path     = "/primary"

  tags = local.common_tags

  depends_on = [terraform_data.safety_gate]
}
