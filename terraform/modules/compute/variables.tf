variable "name_prefix" {
  description = "Prefix applied to all compute and IAM resource names"
  type        = string
}

variable "vpc_id" {
  description = "ID of the 3-tier VPC"
  type        = string
}

variable "public_subnet_ids" {
  description = "Tier 1 (Public) subnet IDs across 2 AZs for the internet-facing ALB"
  type        = list(string)
}

variable "app_subnet_ids" {
  description = "Tier 2 (Private App) subnet IDs for placing the Kubernetes EC2 node"
  type        = list(string)
}

variable "alb_security_group_id" {
  description = "Security Group ID attached to the Tier 1 ALB"
  type        = string
}

variable "k8s_node_security_group_id" {
  description = "Security Group ID attached to the Tier 2 Kubernetes node"
  type        = string
}

variable "k8s_instance_type" {
  description = "x86_64 EC2 instance type for the Kubernetes node"
  type        = string
  default     = "t3a.large"
}

variable "k8s_root_volume_size" {
  description = "Root gp3 EBS volume size in GB"
  type        = number
  default     = 40
}

variable "k8s_ingress_http_port" {
  description = "TCP port on the Tier 2 node where the Kubernetes Ingress controller listens"
  type        = number
  default     = 80
}

variable "ssh_public_key" {
  description = "Optional SSH public key material to create a new AWS Key Pair for SSH-over-SSM"
  type        = string
  default     = ""
}

variable "existing_key_name" {
  description = "Optional existing AWS EC2 Key Pair name (used only when ssh_public_key is empty)"
  type        = string
  default     = ""
}
