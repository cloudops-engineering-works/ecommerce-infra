variable "name_prefix" {
  type = string
}

variable "vpc_cidr" {
  type = string
}

variable "public_subnets" {
  type = map(string)
}

variable "app_subnets" {
  type = map(string)
}

variable "database_subnets" {
  type = map(string)
}

variable "nat_gateway_mode" {
  type = string

  validation {
    condition = contains(
      ["none", "single", "per_az", "regional"],
      var.nat_gateway_mode
    )
    error_message = "Unsupported NAT Gateway mode."
  }
}

variable "aws_region" {
  type = string
}

variable "tags" {
  type    = map(string)
  default = {}
}
