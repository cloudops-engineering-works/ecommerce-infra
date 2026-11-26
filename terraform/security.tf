# =============================================================================
# Tier 1: Application Load Balancer Security Group (Public Entry)
# =============================================================================
resource "aws_security_group" "alb" {
  name_prefix = "${local.name_prefix}-alb-sg-"
  description = "Public HTTP/HTTPS entry for Tier 1 ALB"
  vpc_id      = module.network.vpc_id

  tags = {
    Name = "${local.name_prefix}-alb-sg"
    Tier = "public"
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  security_group_id = aws_security_group.alb.id
  description       = "Allow public HTTP traffic"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "alb_https" {
  security_group_id = aws_security_group.alb.id
  description       = "Allow public HTTPS traffic"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "alb_to_k8s" {
  security_group_id            = aws_security_group.alb.id
  description                  = "Forward HTTP traffic exclusively to Tier 2 Kubernetes Ingress"
  referenced_security_group_id = aws_security_group.k8s_node.id
  from_port                    = var.k8s_ingress_http_port
  to_port                      = var.k8s_ingress_http_port
  ip_protocol                  = "tcp"
}

# =============================================================================
# Tier 2: Kubernetes Node Security Group (Private App — No Port 22)
# =============================================================================
resource "aws_security_group" "k8s_node" {
  name_prefix = "${local.name_prefix}-k8s-node-sg-"
  description = "Private Kubernetes EC2 node firewall (ALB ingress only, SSM outbound)"
  vpc_id      = module.network.vpc_id

  tags = {
    Name = "${local.name_prefix}-k8s-node-sg"
    Tier = "private-app"
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_vpc_security_group_ingress_rule" "k8s_from_alb" {
  security_group_id            = aws_security_group.k8s_node.id
  description                  = "Allow HTTP ingress exclusively from Tier 1 ALB"
  referenced_security_group_id = aws_security_group.alb.id
  from_port                    = var.k8s_ingress_http_port
  to_port                      = var.k8s_ingress_http_port
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "k8s_self" {
  security_group_id            = aws_security_group.k8s_node.id
  description                  = "Allow node-to-node Kubernetes traffic if cluster scales beyond one node"
  referenced_security_group_id = aws_security_group.k8s_node.id
  ip_protocol                  = "-1"
}

resource "aws_vpc_security_group_egress_rule" "k8s_outbound" {
  security_group_id = aws_security_group.k8s_node.id
  description       = "Allow outbound traffic for SSM, GHCR/ECR pulls, GitHub, and Tier 3 RDS"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

# =============================================================================
# Tier 3: RDS PostgreSQL Security Group (Private Data — Zero Egress)
# =============================================================================
resource "aws_security_group" "rds" {
  name_prefix = "${local.name_prefix}-rds-sg-"
  description = "Allow PostgreSQL strictly from Tier 2 Kubernetes nodes"
  vpc_id      = module.network.vpc_id

  tags = {
    Name = "${local.name_prefix}-rds-sg"
    Tier = "private-data"
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_vpc_security_group_ingress_rule" "rds_from_k8s" {
  security_group_id            = aws_security_group.rds.id
  description                  = "Allow PostgreSQL exclusively from Tier 2 Kubernetes node"
  referenced_security_group_id = aws_security_group.k8s_node.id
  from_port                    = 5432
  to_port                      = 5432
  ip_protocol                  = "tcp"
}
