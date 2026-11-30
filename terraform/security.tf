resource "aws_security_group" "alb" {
  name        = "${var.project}-alb-sg"
  description = "Application Load Balancer: the only group open to the internet"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "${var.project}-alb-sg"
  }
}

resource "aws_security_group" "node" {
  name        = "${var.project}-node-sg"
  description = "K3s node: reachable only from the load balancer"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "${var.project}-node-sg"
  }
}

resource "aws_security_group" "database" {
  name        = "${var.project}-db-sg"
  description = "RDS: reachable only from the K3s node"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "${var.project}-db-sg"
  }
}

# ALB: HTTP and HTTPS from the internet
resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  security_group_id = aws_security_group.alb.id
  description       = "HTTP from the internet"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
}

# Opened now so adding an HTTPS listener later needs no security change
resource "aws_vpc_security_group_ingress_rule" "alb_https" {
  security_group_id = aws_security_group.alb.id
  description       = "HTTPS from the internet"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}

# ALB: may only send traffic to the node's ingress NodePort
resource "aws_vpc_security_group_egress_rule" "alb_to_node" {
  security_group_id            = aws_security_group.alb.id
  description                  = "Ingress NodePort on the K3s node"
  referenced_security_group_id = aws_security_group.node.id
  from_port                    = var.ingress_node_port
  to_port                      = var.ingress_node_port
  ip_protocol                  = "tcp"
}

# Node: accepts only the ALB, only on the ingress NodePort. No SSH rule at all:
# administration goes through SSM Session Manager.
resource "aws_vpc_security_group_ingress_rule" "node_from_alb" {
  security_group_id            = aws_security_group.node.id
  description                  = "Ingress NodePort from the load balancer"
  referenced_security_group_id = aws_security_group.alb.id
  from_port                    = var.ingress_node_port
  to_port                      = var.ingress_node_port
  ip_protocol                  = "tcp"
}

# Node: outbound to anywhere, through the NAT gateway (K3s install, image pulls, SSM, RDS)
resource "aws_vpc_security_group_egress_rule" "node_all" {
  security_group_id = aws_security_group.node.id
  description       = "All outbound traffic"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

# Database: PostgreSQL from the node only
resource "aws_vpc_security_group_ingress_rule" "database_from_node" {
  security_group_id            = aws_security_group.database.id
  description                  = "PostgreSQL from the K3s node"
  referenced_security_group_id = aws_security_group.node.id
  from_port                    = 5432
  to_port                      = 5432
  ip_protocol                  = "tcp"
}

# Database server: outbound HTTP and HTTPS only (apt, SSM)
resource "aws_vpc_security_group_egress_rule" "database_http" {
  security_group_id = aws_security_group.database.id
  description       = "HTTP for package downloads"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "database_https" {
  security_group_id = aws_security_group.database.id
  description       = "HTTPS for packages and SSM"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}
