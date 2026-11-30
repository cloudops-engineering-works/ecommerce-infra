variable "region" {
  description = "AWS region for all resources"
  type        = string
  default     = "ap-south-1"
}

variable "project" {
  description = "Project name, used as a prefix for resource names and in tags"
  type        = string
  default     = "ecommerce"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zones" {
  description = "Availability zones to spread the subnets across"
  type        = list(string)
  default     = ["ap-south-1a", "ap-south-1b"]
}

variable "ingress_node_port" {
  description = "NodePort on the K3s node where the ingress controller listens for ALB traffic (30000-32767)"
  type        = number
  default     = 30080
}

variable "ecr_keep_images" {
  description = "Number of most recent images to keep in each ECR repository"
  type        = number
  default     = 20
}

variable "github_org" {
  description = "GitHub organization that owns the application repositories"
  type        = string
  default     = "cloudops-engineering-works"
}

variable "github_repositories" {
  description = "Application repositories allowed to push images, keyed by ECR repository suffix"
  type        = map(string)
  default = {
    backend  = "ecommerce-backend"
    frontend = "ecommerce-frontend"
  }
}

variable "github_environments" {
  description = "GitHub Environments allowed to assume the CI roles"
  type        = list(string)
  default     = ["staging", "production"]
}
