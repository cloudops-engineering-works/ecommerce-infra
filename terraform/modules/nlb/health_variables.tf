variable "health_check_protocol" {
  type = string

  validation {
    condition     = contains(["TCP", "HTTP"], var.health_check_protocol)
    error_message = "Health check protocol must be TCP or HTTP."
  }
}

variable "health_check_port" {
  type = number
}

variable "health_check_path" {
  type    = string
  default = null
}
