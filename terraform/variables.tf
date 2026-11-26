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
