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

variable "kubernetes_nodeport_range" {
  description = "Kubernetes NodePort range"
  type = object({
    from = number
    to   = number
  })

  default = {
    from = 30000
    to   = 32767
  }

  validation {
    condition = (
      var.kubernetes_nodeport_range.from >= 1 &&
      var.kubernetes_nodeport_range.to <= 65535 &&
      var.kubernetes_nodeport_range.from <= var.kubernetes_nodeport_range.to
    )
    error_message = "NodePort range must be valid, between ports 1 and 65535, with from less than or equal to to."
  }
}