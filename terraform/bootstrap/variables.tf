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
  description = "Infrastructure environment managed by this bootstrap configuration."
  type        = string
  default     = "lab"
  nullable    = false

  validation {
    condition     = var.environment == "lab"
    error_message = "This bootstrap configuration supports only the lab environment."
  }
}

variable "aws_region" {
  description = "AWS region in which the Terraform state bucket will be created."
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
