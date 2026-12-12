# All rules for these groups are separate aws_vpc_security_group_*_rule
# resources. Inline ingress/egress arguments (even an empty egress = []) must
# not be mixed with them: Terraform would keep removing the separate rules.
resource "aws_security_group" "alb" {
  name        = "${var.project_name}-alb-sg"
  description = "Security group for the public Application Load Balancer"
  vpc_id      = var.vpc_id

  tags = {
    Name        = "${var.project_name}-alb-sg"
    Environment = "production"
    Project     = var.project_name
    ManagedBy   = "Terraform"
  }
}

resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  for_each = toset(var.allowed_http_cidrs)

  security_group_id = aws_security_group.alb.id

  description = "Allow HTTP traffic from ${each.value}"
  cidr_ipv4   = each.value
  from_port   = 80
  to_port     = 80
  ip_protocol = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "alb_https" {
  for_each = toset(var.allowed_http_cidrs)

  security_group_id = aws_security_group.alb.id

  description = "Allow HTTPS traffic from ${each.value}"
  cidr_ipv4   = each.value
  from_port   = 443
  to_port     = 443
  ip_protocol = "tcp"
}

# The ALB only ever talks to the ingress controller's NodePort, so only that
# one port is open between the two groups (requests and health checks)
resource "aws_vpc_security_group_egress_rule" "alb_to_nodes" {
  security_group_id = aws_security_group.alb.id

  description                  = "Allow traffic to the ingress controller NodePort"
  referenced_security_group_id = aws_security_group.kubernetes_nodes.id
  from_port                    = var.ingress_node_port
  to_port                      = var.ingress_node_port
  ip_protocol                  = "tcp"
}




resource "aws_security_group" "kubernetes_nodes" {
  name        = "${var.project_name}-k8s-nodes-sg"
  description = "Security group for Kubernetes control-plane and worker nodes"
  vpc_id      = var.vpc_id

  tags = {
    Name        = "${var.project_name}-k8s-nodes-sg"
    Environment = "production"
    Project     = var.project_name
    ManagedBy   = "Terraform"
  }
}

resource "aws_vpc_security_group_ingress_rule" "nodes_from_alb" {
  security_group_id = aws_security_group.kubernetes_nodes.id

  description                  = "Allow application traffic from the ALB to the ingress controller NodePort"
  referenced_security_group_id = aws_security_group.alb.id
  from_port                    = var.ingress_node_port
  to_port                      = var.ingress_node_port
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "nodes_internal" {
  security_group_id = aws_security_group.kubernetes_nodes.id

  description                  = "Allow communication between Kubernetes nodes"
  referenced_security_group_id = aws_security_group.kubernetes_nodes.id
  ip_protocol                  = "-1"
}

# Terraform removes AWS's default "allow all outbound" rule from every security
# group it creates, so without this rule the nodes could not reach each other,
# the NAT gateway (packages, snaps, container images) or SSM.
resource "aws_vpc_security_group_egress_rule" "nodes_all" {
  security_group_id = aws_security_group.kubernetes_nodes.id

  description = "Allow all outbound traffic from Kubernetes nodes"
  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "-1"
}



# Self-managed Postgres servers: reachable only from the Kubernetes nodes and
# from each other (replication). No SSH: admin access goes through SSM.
resource "aws_security_group" "database" {
  name        = "${var.project_name}-db-sg"
  description = "Security group for the self-managed PostgreSQL servers"
  vpc_id      = var.vpc_id

  tags = {
    Name        = "${var.project_name}-db-sg"
    Environment = "production"
    Project     = var.project_name
    ManagedBy   = "Terraform"
  }
}

resource "aws_vpc_security_group_ingress_rule" "database_from_nodes" {
  security_group_id = aws_security_group.database.id

  description                  = "Allow PostgreSQL connections from Kubernetes nodes"
  referenced_security_group_id = aws_security_group.kubernetes_nodes.id
  from_port                    = var.database_port
  to_port                      = var.database_port
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "database_replication" {
  security_group_id = aws_security_group.database.id

  description                  = "Allow streaming replication between the PostgreSQL servers"
  referenced_security_group_id = aws_security_group.database.id
  from_port                    = var.database_port
  to_port                      = var.database_port
  ip_protocol                  = "tcp"
}

# Outbound through the NAT gateway: package installs and SSM
resource "aws_vpc_security_group_egress_rule" "database_all" {
  security_group_id = aws_security_group.database.id

  description = "Allow all outbound traffic from the PostgreSQL servers"
  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "-1"
}
