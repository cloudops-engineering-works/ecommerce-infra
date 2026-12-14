locals {
  public_ingress = {
    alb_http  = { group = "alb", port = 80 }
    alb_https = { group = "alb", port = 443 }
  }

  internal_connections = {
    alb_to_kubernetes = {
      source = "alb", target = "kubernetes", port = 30080
    }

    kubernetes_to_api_nlb = {
      source = "kubernetes", target = "api_nlb", port = 6443
    }

    api_nlb_to_kubernetes = {
      source = "api_nlb", target = "kubernetes", port = 6443
    }

    kubernetes_to_db_nlb = {
      source = "kubernetes", target = "db_nlb", port = 5432
    }

    db_nlb_to_postgresql = {
      source = "db_nlb", target = "postgresql", port = 5432
    }

    db_nlb_to_patroni = {
      source = "db_nlb", target = "postgresql", port = 8008
    }

    kubernetes_to_postgres_exporter = {
      source = "kubernetes", target = "postgresql", port = 9187
    }
  }

  postgresql_peer_ports = toset([
    "5432",
    "8008",
    "2379",
    "2380"
  ])

  external_egress = {
    kubernetes_http  = { group = "kubernetes", port = 80 }
    kubernetes_https = { group = "kubernetes", port = 443 }
    postgresql_http  = { group = "postgresql", port = 80 }
    postgresql_https = { group = "postgresql", port = 443 }
  }
}

resource "aws_vpc_security_group_ingress_rule" "public" {
  for_each = local.public_ingress

  security_group_id = aws_security_group.this[each.value.group].id
  description       = each.key
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = each.value.port
  to_port           = each.value.port
}

resource "aws_vpc_security_group_ingress_rule" "internal" {
  for_each = local.internal_connections

  security_group_id            = aws_security_group.this[each.value.target].id
  referenced_security_group_id = aws_security_group.this[each.value.source].id
  description                  = each.key
  ip_protocol                  = "tcp"
  from_port                    = each.value.port
  to_port                      = each.value.port
}

resource "aws_vpc_security_group_egress_rule" "internal" {
  for_each = local.internal_connections

  security_group_id            = aws_security_group.this[each.value.source].id
  referenced_security_group_id = aws_security_group.this[each.value.target].id
  description                  = each.key
  ip_protocol                  = "tcp"
  from_port                    = each.value.port
  to_port                      = each.value.port
}

resource "aws_vpc_security_group_ingress_rule" "kubernetes_peer" {
  security_group_id            = aws_security_group.this["kubernetes"].id
  referenced_security_group_id = aws_security_group.this["kubernetes"].id

  description = "Kubernetes cluster peer communication"
  ip_protocol = "-1"
}

resource "aws_vpc_security_group_egress_rule" "kubernetes_peer" {
  security_group_id            = aws_security_group.this["kubernetes"].id
  referenced_security_group_id = aws_security_group.this["kubernetes"].id

  description = "Kubernetes cluster peer communication"
  ip_protocol = "-1"
}

resource "aws_vpc_security_group_ingress_rule" "postgresql_peer" {
  for_each = local.postgresql_peer_ports

  security_group_id            = aws_security_group.this["postgresql"].id
  referenced_security_group_id = aws_security_group.this["postgresql"].id

  description = "PostgreSQL HA peer port ${each.key}"
  ip_protocol = "tcp"
  from_port   = tonumber(each.key)
  to_port     = tonumber(each.key)
}

resource "aws_vpc_security_group_egress_rule" "postgresql_peer" {
  for_each = local.postgresql_peer_ports

  security_group_id            = aws_security_group.this["postgresql"].id
  referenced_security_group_id = aws_security_group.this["postgresql"].id

  description = "PostgreSQL HA peer port ${each.key}"
  ip_protocol = "tcp"
  from_port   = tonumber(each.key)
  to_port     = tonumber(each.key)
}

resource "aws_vpc_security_group_egress_rule" "external" {
  for_each = local.external_egress

  security_group_id = aws_security_group.this[each.value.group].id
  description       = each.key
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = each.value.port
  to_port           = each.value.port
}
