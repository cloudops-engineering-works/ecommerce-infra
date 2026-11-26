resource "local_file" "ansible_inventory" {
  filename        = "${path.module}/../ansible/inventory.ini"
  file_permission = "0644"

  content = templatefile("${path.module}/templates/inventory.ini.tftpl", {
    k8s_instance_id = module.compute.k8s_node_instance_id
    aws_region      = var.aws_region
    alb_dns_name    = module.compute.alb_dns_name
    rds_address     = try(module.database[0].db_address, "postgres")
    rds_port        = try(module.database[0].db_port, 5432)
  })
}
