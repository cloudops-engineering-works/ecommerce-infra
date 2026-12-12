variable "aws_region" {
  description = "AWS region for the state bucket"
  type        = string
  default     = "ap-south-1"
}

variable "project_name" {
  description = "Name of the project, used in the bucket name"
  type        = string
  default     = "ecommerce"
}

variable "force_destroy" {
  description = "Allow terraform destroy to delete the bucket with all state versions in it. Set true only for the final cleanup"
  type        = bool
  default     = false
}
