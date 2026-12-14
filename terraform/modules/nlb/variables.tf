variable "name" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "subnet_ids" {
  type = list(string)
}

variable "security_group_id" {
  type = string
}

variable "instance_ids" {
  type = map(string)
}

variable "listener_port" {
  type = number
}

variable "target_port" {
  type = number
}

variable "tags" {
  type    = map(string)
  default = {}
}
