
variable "project_name" {
  description = "Name of the project"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string

  validation {
    condition     = can(cidrnetmask(var.vpc_cidr))
    error_message = "The VPC CIDR must be a valid IPv4 CIDR block."
  }
}

variable "availability_zones" {
  description = "Availability Zones used by the network"
  type        = list(string)

  validation {
    condition     = length(var.availability_zones) >= 2
    error_message = "At least two Availability Zones must be provided."
  }

  validation {
    condition     = length(distinct(var.availability_zones)) == length(var.availability_zones)
    error_message = "Availability Zones must be unique."
  }

}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets"
  type        = list(string)

  validation {
    condition     = length(var.public_subnet_cidrs) == length(var.availability_zones)
    error_message = "The number of public subnet CIDRs must match the number of Availability Zones."
  }

  validation {
    condition = alltrue([
      for cidr in var.public_subnet_cidrs :
      can(cidrnetmask(cidr))
    ])
    error_message = "All public subnet CIDRs must be valid IPv4 CIDR blocks."
  }
}



variable "private_app_subnet_cidrs" {
  description = "CIDR blocks for private application subnets"
  type        = list(string)

  validation {
    condition     = length(var.private_app_subnet_cidrs) == length(var.availability_zones)
    error_message = "The number of private application subnet CIDRs must match the number of Availability Zones."
  }

  validation {
    condition = alltrue([
      for cidr in var.private_app_subnet_cidrs :
      can(cidrnetmask(cidr))
    ])
    error_message = "All private application subnet CIDRs must be valid IPv4 CIDR blocks."
  }
}

variable "private_db_subnet_cidrs" {
  description = "CIDR blocks for private database subnets"
  type        = list(string)

  validation {
    condition     = length(var.private_db_subnet_cidrs) == length(var.availability_zones)
    error_message = "The number of private database subnet CIDRs must match the number of Availability Zones."
  }

  validation {
    condition = alltrue([
      for cidr in var.private_db_subnet_cidrs :
      can(cidrnetmask(cidr))
    ])
    error_message = "All private database subnet CIDRs must be valid IPv4 CIDR blocks."
  }
}

variable "enable_nat_gateway" {
  description = "Whether to create a NAT Gateway"
  type        = bool
  default     = true
}

variable "enable_database_internet_access" {
  description = "Whether the database subnets route outbound traffic through the NAT Gateway (needed to install packages and reach SSM)"
  type        = bool
  default     = true
}

variable "aws_region" {
  description = "AWS region of the VPC, used for the S3 gateway endpoint"
  type        = string
}
