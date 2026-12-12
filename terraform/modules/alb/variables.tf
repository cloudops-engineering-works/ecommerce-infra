variable "project_name" {
  description = "Name of the project"
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC"
  type        = string
}

variable "public_subnet_ids" {
  description = "Public subnet IDs the ALB runs in (one per AZ)"
  type        = list(string)

  validation {
    condition     = length(var.public_subnet_ids) >= 2
    error_message = "An ALB needs public subnets in at least two Availability Zones."
  }
}

variable "alb_security_group_id" {
  description = "Security group ID of the ALB"
  type        = string
}

variable "worker_instance_ids" {
  description = "EC2 instance IDs of the Kubernetes workers the ALB sends traffic to"
  type        = list(string)
}

variable "ingress_node_port" {
  description = "NodePort of the ingress controller on the workers"
  type        = number
}

variable "domain_name" {
  description = "Domain managed in Cloudflare, for example example.com"
  type        = string
}

variable "subdomains" {
  description = "First-level subdomains to point at the ALB (shop becomes shop.<domain>)"
  type        = list(string)

  validation {
    condition     = alltrue([for subdomain in var.subdomains : can(regex("^[a-z0-9-]+$", subdomain))])
    error_message = "Use first-level subdomains only (letters, digits and hyphens, no dots): Cloudflare's free certificate does not cover deeper names."
  }
}

variable "cloudflare_proxied" {
  description = "Whether the hostname records go through Cloudflare's proxy (set the zone's SSL/TLS mode to Full (strict))"
  type        = bool
  default     = true
}

variable "health_check_path" {
  description = "Path the ALB health check requests on the ingress NodePort"
  type        = string
  default     = "/"
}

variable "health_check_matcher" {
  description = "HTTP codes that count as healthy. 200-499 means the ingress controller answered"
  type        = string
  default     = "200-499"
}
