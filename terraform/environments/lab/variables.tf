variable "project_name" {
  description = "Name of the infrastructure project."
  type        = string
  default     = "ecommerce"
  nullable    = false

  validation {
    condition = (
      length(var.project_name) >= 3 &&
      length(var.project_name) <= 20 &&
      can(regex("^[a-z][a-z0-9-]*[a-z0-9]$", var.project_name))
    )

    error_message = "Project name must contain 3-20 lowercase alphanumeric characters or hyphens, start with a letter, and end with a letter or number."
  }
}

variable "environment" {
  description = "Infrastructure environment managed by this lab configuration."
  type        = string
  default     = "lab"
  nullable    = false

  validation {
    condition     = var.environment == "lab"
    error_message = "This lab configuration supports only the lab environment."
  }
}

variable "aws_region" {
  description = "AWS region in which the lab infrastructure will be created."
  type        = string
  default     = "eu-north-1"
  nullable    = false

  validation {
    condition     = var.aws_region == "eu-north-1"
    error_message = "The ecommerce lab must use eu-north-1."
  }
}

variable "aws_profile" {
  description = "Named AWS CLI profile used for authentication."
  type        = string
  default     = "ecommerce-lab"
  nullable    = false

  validation {
    condition     = var.aws_profile == "ecommerce-lab"
    error_message = "The ecommerce lab must use the ecommerce-lab AWS profile."
  }
}

variable "expected_aws_account_id" {
  description = "Expected AWS account ID used to prevent deployment into an unintended account."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[0-9]{12}$", var.expected_aws_account_id))
    error_message = "Expected AWS account ID must contain exactly 12 digits."
  }
}

variable "free_plan_confirmed" {
  description = "Explicit operator confirmation that the AWS Free Plan preflight has passed."
  type        = bool
  default     = false
  nullable    = false
}

variable "additional_tags" {
  description = "Additional resource tags supplied by the operator."
  type        = map(string)
  default     = {}
  nullable    = false
}

# Network configuration

variable "vpc_cidr" {
  description = "Primary IPv4 CIDR block for the lab VPC."
  type        = string
  default     = "10.0.0.0/16"
  nullable    = false

  validation {
    condition     = var.vpc_cidr == "10.0.0.0/16"
    error_message = "The lab VPC must use 10.0.0.0/16."
  }
}

variable "availability_zones" {
  description = "Availability Zones used by the HA infrastructure."
  type        = set(string)
  nullable    = false

  default = [
    "eu-north-1a",
    "eu-north-1b",
    "eu-north-1c"
  ]

  validation {
    condition = var.availability_zones == toset([
      "eu-north-1a",
      "eu-north-1b",
      "eu-north-1c"
    ])

    error_message = "The HA lab requires eu-north-1a, eu-north-1b and eu-north-1c."
  }
}

variable "nat_gateway_mode" {
  description = "NAT Gateway deployment strategy."
  type        = string
  default     = "regional"
  nullable    = false

  validation {
    condition = contains(
      ["none", "single", "per_az", "regional"],
      var.nat_gateway_mode
    )

    error_message = "NAT Gateway mode must be none, single, per_az or regional."
  }
}

# Kubernetes configuration

variable "kubernetes" {
  description = "Configuration of each combined Kubernetes control-plane and worker node."

  type = object({
    instance_type = string
    root_disk_gib = number
  })

  default = {
    instance_type = "m7i-flex.large"
    root_disk_gib = 30
  }

  nullable = false

  validation {
    condition = (
      var.kubernetes.instance_type == "m7i-flex.large" &&
      var.kubernetes.root_disk_gib == 30
    )

    error_message = "The approved Kubernetes configuration is m7i-flex.large with a 30 GiB root volume."
  }
}

# PostgreSQL configuration

variable "postgresql" {
  description = "Configuration of each PostgreSQL HA node."

  type = object({
    instance_type = string
    root_disk_gib = number
    data_disk_gib = number
  })

  default = {
    instance_type = "t3.small"
    root_disk_gib = 20
    data_disk_gib = 20
  }

  nullable = false

  validation {
    condition = (
      var.postgresql.instance_type == "t3.small" &&
      var.postgresql.root_disk_gib == 20 &&
      var.postgresql.data_disk_gib == 20
    )

    error_message = "The approved PostgreSQL configuration is t3.small with 20 GiB root and data volumes."
  }
}
