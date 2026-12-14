variable "nodes" {
  type = map(object({
    name              = string
    availability_zone = string
    private_ip        = string
    instance_type     = string
    root_disk_gib     = number
    data_disk_gib     = optional(number, 0)
  }))
}

variable "ami_id" {
  type = string
}

variable "subnet_ids" {
  type = map(string)
}

variable "security_group_ids" {
  type = list(string)
}

variable "instance_profile_name" {
  type = string
}

variable "key_name" {
  type = string
}

variable "component" {
  type = string
}

variable "tags" {
  type    = map(string)
  default = {}
}
