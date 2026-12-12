variable "project_name" {
  description = "Name of the project"
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC where security groups will be created"
  type        = string
}

variable "allowed_http_cidrs" {
  description = "CIDR ranges allowed to access the application over HTTP and HTTPS"
  type        = list(string)
  default     = ["0.0.0.0/0"]

  validation {
    condition = (
      length(var.allowed_http_cidrs) > 0 &&
      alltrue([
        for cidr in var.allowed_http_cidrs :
        can(cidrnetmask(cidr))
      ])
    )
    error_message = "At least one valid IPv4 CIDR block must be provided."
  }
}

variable "ingress_node_port" {
  description = "NodePort of the ingress controller, the only port the ALB may reach on the nodes"
  type        = number
  default     = 30080

  validation {
    condition     = var.ingress_node_port >= 30000 && var.ingress_node_port <= 32767
    error_message = "The ingress NodePort must be in the Kubernetes NodePort range, 30000-32767."
  }
}

variable "database_port" {
  description = "PostgreSQL port"
  type        = number
  default     = 5432
}
