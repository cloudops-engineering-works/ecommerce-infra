variable "name_prefix" {
  description = "Prefix applied to all network resource names"
  type        = string
}

variable "vpc_cidr" {
  description = "Primary IPv4 CIDR block for the VPC"
  type        = string
}

variable "az_count" {
  description = "Number of Availability Zones to span (minimum 2 for ALB and RDS)"
  type        = number
  default     = 2

  validation {
    condition     = var.az_count >= 2 && var.az_count <= 3
    error_message = "az_count must be 2 or 3 to satisfy AWS multi-AZ requirements for ALB and RDS."
  }
}

variable "nat_instance_type" {
  description = "ARM64 EC2 instance type for the cost-optimized fck-nat instance"
  type        = string
  default     = "t4g.nano"
}
