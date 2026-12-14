output "ubuntu_ami_id" {
  value = local.ubuntu_ami_id
}

output "kubernetes_instance_ids" {
  value = module.kubernetes.instance_ids
}

output "postgresql_instance_ids" {
  value = module.postgresql.instance_ids
}

output "kubernetes_private_ips" {
  value = module.kubernetes.private_ips
}

output "postgresql_private_ips" {
  value = module.postgresql.private_ips
}

output "postgresql_data_volume_ids" {
  value = module.postgresql.data_volume_ids
}

output "ansible_nodes" {
  value = {
    kubernetes = module.kubernetes.nodes
    postgresql = module.postgresql.nodes
  }
}

output "compute_summary" {
  value = {
    kubernetes = module.kubernetes.compute_summary
    postgresql = module.postgresql.compute_summary

    total_instances = (
      module.kubernetes.compute_summary.instances +
      module.postgresql.compute_summary.instances
    )

    total_storage_gib = (
      module.kubernetes.compute_summary.total_storage +
      module.postgresql.compute_summary.total_storage
    )
  }
}
