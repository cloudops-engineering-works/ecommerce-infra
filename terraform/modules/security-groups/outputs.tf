output "security_group_ids" {
  value = {
    for key, group in aws_security_group.this :
    key => group.id
  }
}

output "security_summary" {
  value = {
    security_groups = length(aws_security_group.this)

    public_ingress_rules = length(
      aws_vpc_security_group_ingress_rule.public
    )

    internal_connections = length(
      local.internal_connections
    )

    postgresql_peer_ports = sort([
      for port in local.postgresql_peer_ports :
      tonumber(port)
    ])

    external_egress_rules = length(
      aws_vpc_security_group_egress_rule.external
    )

    public_ingress_ports = sort([
      for rule in local.public_ingress :
      tostring(rule.port)
    ])
  }
}
