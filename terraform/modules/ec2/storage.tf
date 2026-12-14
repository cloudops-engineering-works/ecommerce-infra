locals {
  data_nodes = {
    for key, node in var.nodes :
    key => node
    if node.data_disk_gib > 0
  }
}

resource "aws_ebs_volume" "data" {
  for_each = local.data_nodes

  availability_zone = each.value.availability_zone

  type       = "gp3"
  size       = each.value.data_disk_gib
  encrypted  = true
  iops       = 3000
  throughput = 125

  tags = merge(var.tags, {
    Name      = "${each.value.name}-data"
    Component = var.component
  })
}

resource "aws_volume_attachment" "data" {
  for_each = local.data_nodes

  device_name = "/dev/sdf"
  volume_id   = aws_ebs_volume.data[each.key].id
  instance_id = aws_instance.node[each.key].id
}
