variable "project_name" {
  description = "Name of the project"
  type        = string
}

variable "ami_id" {
  description = "AMI ID used for Kubernetes EC2 instances"
  type        = string
}

variable "key_name" {
  description = "Name of the EC2 key pair Ansible uses (over SSM)"
  type        = string
}

variable "control_plane_instance_type" {
  description = "EC2 instance type for Kubernetes control-plane nodes"
  type        = string
  default     = "t3.large"
}

variable "worker_instance_type" {
  description = "EC2 instance type for Kubernetes worker nodes"
  type        = string
  default     = "t3.large"
}

variable "control_plane_count" {
  description = "Number of Kubernetes control-plane nodes"
  type        = number
  default     = 3

  validation {
    condition     = var.control_plane_count == 3
    error_message = "This architecture requires exactly three control-plane nodes."
  }
}

variable "worker_count" {
  description = "Number of Kubernetes worker nodes"
  type        = number
  default     = 3

  validation {
    condition     = var.worker_count >= 3
    error_message = "At least three worker nodes are required, one per Availability Zone, so every AZ serves traffic."
  }
}

variable "private_app_subnet_ids" {
  description = "Private application subnet IDs for Kubernetes instances"
  type        = list(string)

  validation {
    condition     = length(var.private_app_subnet_ids) >= 3
    error_message = "Three private application subnets (one per AZ) are required, so each control-plane node gets its own AZ."
  }
}

variable "kubernetes_nodes_security_group_id" {
  description = "Security group ID attached to Kubernetes EC2 instances"
  type        = string
}