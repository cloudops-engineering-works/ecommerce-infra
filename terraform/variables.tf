variable "project_name" {
  description = "Short prefix used to name and tag all AWS resources"
  type        = string
  default     = "ecommerce"

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.project_name))
    error_message = "project_name must contain only lowercase letters, numbers, and hyphens (required by AWS S3/ECR/RDS naming rules)."
  }
}

variable "environment" {
  description = "Logical label for this lab deployment (e.g., homelab, dev, prod)"
  type        = string
  default     = "homelab"
}

variable "aws_region" {
  description = "AWS region where the 3-tier VPC and resources will be created"
  type        = string
  default     = "ap-south-1"
}

variable "vpc_cidr" {
  description = "Primary IPv4 CIDR block for the 3-tier VPC (avoids overlap with K8s pod/service CIDRs)"
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrnetmask(var.vpc_cidr))
    error_message = "vpc_cidr must be a valid IPv4 CIDR block (e.g., 10.0.0.0/16)."
  }
}

variable "nat_instance_type" {
  description = "ARM64 instance type for the Tier 1 fck-nat outbound NAT instance"
  type        = string
  default     = "t4g.nano"
}

variable "k8s_ingress_http_port" {
  description = "TCP port on the Tier 2 Kubernetes node where the Ingress controller listens for ALB traffic"
  type        = number
  default     = 80

  validation {
    condition     = var.k8s_ingress_http_port >= 1 && var.k8s_ingress_http_port <= 65535
    error_message = "k8s_ingress_http_port must be a valid TCP port between 1 and 65535."
  }
}

variable "ecr_repositories" {
  description = "List of ECR repository names to provision for application container images"
  type        = list(string)
  default     = ["ecommerce-frontend", "ecommerce-backend"]
}

variable "k8s_instance_type" {
  description = "x86_64 EC2 instance type for the Tier 2 Kubernetes node (minimum 8 GB RAM recommended)"
  type        = string
  default     = "t3a.large"
}

variable "k8s_root_volume_size" {
  description = "Root gp3 EBS volume size in GB for the Tier 2 Kubernetes node"
  type        = number
  default     = 40

  validation {
    condition     = var.k8s_root_volume_size >= 30
    error_message = "k8s_root_volume_size must be at least 30 GB to hold OS, container images, and monitoring storage."
  }
}

variable "ssh_public_key" {
  description = "SSH public key string used to create an AWS key pair for SSH-over-SSM access"
  type        = string
  default     = ""
}

variable "existing_key_name" {
  description = "Existing AWS EC2 key pair name (used only if ssh_public_key is empty)"
  type        = string
  default     = ""
}

variable "create_rds" {
  description = "Set true to provision Tier 3 Private RDS PostgreSQL inside the DB Subnet Group"
  type        = bool
  default     = true
}

variable "db_instance_class" {
  description = "RDS PostgreSQL instance class (db.t4g.micro is AWS Free Tier eligible)"
  type        = string
  default     = "db.t4g.micro"
}

variable "db_name" {
  description = "Initial PostgreSQL database name"
  type        = string
  default     = "vendure"
}

variable "db_username" {
  description = "Master PostgreSQL username"
  type        = string
  default     = "vendure"
}

variable "db_password" {
  description = "Master PostgreSQL password (supply in terraform.tfvars or TF_VAR_db_password)"
  type        = string
  sensitive   = true
  default     = ""
}
