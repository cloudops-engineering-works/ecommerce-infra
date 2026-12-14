output "instance_ids" {
  value = {
    for key, instance in aws_instance.node :
    key => instance.id
  }
}

output "private_ips" {
  value = {
    for key, instance in aws_instance.node :
    key => instance.private_ip
  }
}

output "nodes" {
  value = {
    for key, instance in aws_instance.node :
    key => {
      instance_id       = instance.id
      name              = var.nodes[key].name
      private_ip        = instance.private_ip
      availability_zone = var.nodes[key].availability_zone
      instance_type     = instance.instance_type
      root_disk_gib     = var.nodes[key].root_disk_gib
      data_disk_gib     = var.nodes[key].data_disk_gib
    }
  }
}

output "data_volume_ids" {
  value = {
    for key, volume in aws_ebs_volume.data :
    key => volume.id
  }
}

output "compute_summary" {
  value = {
    instances    = length(aws_instance.node)
    data_volumes = length(aws_ebs_volume.data)
    root_storage = sum([for node in var.nodes : node.root_disk_gib])
    data_storage = sum([for node in var.nodes : node.data_disk_gib])
    total_storage = sum([
      for node in var.nodes :
      node.root_disk_gib + node.data_disk_gib
    ])
    public_ip_enabled = anytrue([
      for node in aws_instance.node :
      node.associate_public_ip_address
    ])
    imdsv2_required = alltrue([
      for node in aws_instance.node :
      node.metadata_options[0].http_tokens == "required"
    ])
  }
}
