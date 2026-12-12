variable "project_name" {
  description = "Name of the project"
  type        = string
}

variable "ami_id" {
  description = "AMI ID used for the PostgreSQL servers"
  type        = string
}

variable "key_name" {
  description = "Name of the EC2 key pair Ansible uses (over SSM)"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type for the PostgreSQL servers"
  type        = string
  default     = "t3.small"
}

variable "volume_size" {
  description = "Root volume size in GiB, which also holds the PostgreSQL data"
  type        = number
  default     = 30
}

variable "private_db_subnet_ids" {
  description = "Private database subnet IDs; the primary goes in the first, the replica in the second"
  type        = list(string)

  validation {
    condition     = length(var.private_db_subnet_ids) >= 2
    error_message = "At least two private database subnets are required, so the primary and replica are in different AZs."
  }
}

variable "database_security_group_id" {
  description = "Security group ID attached to the PostgreSQL servers"
  type        = string
}
