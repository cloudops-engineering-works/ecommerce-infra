output "application_url" {
  value = "http://${module.alb.dns_name}"
}

output "kubernetes_api_endpoint" {
  value = "https://${module.api_nlb.dns_name}:6443"
}

output "postgresql_endpoint" {
  value = module.db_nlb.dns_name
}

output "load_balancer_target_groups" {
  value = {
    application = module.alb.target_group_arn
    api         = module.api_nlb.target_group_arn
    database    = module.db_nlb.target_group_arn
  }
}

output "load_balancer_summary" {
  value = {
    application = module.alb.summary
    api         = module.api_nlb.summary
    database    = module.db_nlb.summary
  }
}
