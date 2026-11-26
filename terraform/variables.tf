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
