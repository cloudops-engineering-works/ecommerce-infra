locals {
  name_prefix = "${var.project_name}-${var.environment}"

  common_tags = merge(
    var.additional_tags,
    {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "Terraform"
      Purpose     = "HomeLab"
      Component   = "Infrastructure"
    }
  )

  # Stable Availability Zone identifiers.
  az_slots = {
    "eu-north-1a" = 1
    "eu-north-1b" = 2
    "eu-north-1c" = 3
  }

  # Generate subnet CIDRs from stable AZ identifiers.
  public_subnets = {
    for az in var.availability_zones :
    az => cidrsubnet(var.vpc_cidr, 8, local.az_slots[az])
  }

  app_subnets = {
    for az in var.availability_zones :
    az => cidrsubnet(var.vpc_cidr, 8, local.az_slots[az] + 10)
  }

  database_subnets = {
    for az in var.availability_zones :
    az => cidrsubnet(var.vpc_cidr, 8, local.az_slots[az] + 20)
  }

  # One Kubernetes node per Availability Zone.
  kubernetes_nodes = {
    for az in var.availability_zones :
    "k8s-${local.az_slots[az]}" => {
      name              = "${local.name_prefix}-k8s-${local.az_slots[az]}"
      availability_zone = az
      private_ip        = cidrhost(local.app_subnets[az], 10)
      instance_type     = var.kubernetes.instance_type
      root_disk_gib     = var.kubernetes.root_disk_gib
    }
  }

  # One PostgreSQL node per Availability Zone.
  postgresql_nodes = {
    for az in var.availability_zones :
    "db-${local.az_slots[az]}" => {
      name              = "${local.name_prefix}-db-${local.az_slots[az]}"
      availability_zone = az
      private_ip        = cidrhost(local.database_subnets[az], 10)
      instance_type     = var.postgresql.instance_type
      root_disk_gib     = var.postgresql.root_disk_gib
      data_disk_gib     = var.postgresql.data_disk_gib
    }
  }

  # Shared EBS configuration.
  ebs_volume_type = "gp3"
  ebs_encrypted   = true

  # Infrastructure service ports.
  service_ports = {
    http             = 80
    https            = 443
    traefik_nodeport = 30080
    kubernetes_api   = 6443
    postgresql       = 5432
    patroni_api      = 8008
  }

  # Planned infrastructure capacity.
  total_nodes = (
    length(local.kubernetes_nodes) +
    length(local.postgresql_nodes)
  )

  total_subnets = (
    length(local.public_subnets) +
    length(local.app_subnets) +
    length(local.database_subnets)
  )

  total_storage_gib = (
    length(local.kubernetes_nodes) *
    var.kubernetes.root_disk_gib
    +
    length(local.postgresql_nodes) *
    (var.postgresql.root_disk_gib + var.postgresql.data_disk_gib)
  )
}
