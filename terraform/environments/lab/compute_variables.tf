variable "ssh_public_key_path" {
  description = "Local path to the lab SSH public key."
  type        = string
  default     = "~/.ssh/ecommerce-lab.pub"
}

variable "ubuntu_ami_id" {
  description = "Optional pinned Ubuntu AMI ID."
  type        = string
  default     = null

  validation {
    condition = (
      var.ubuntu_ami_id == null
      ? true
      : can(regex("^ami-[0-9a-f]+$", var.ubuntu_ami_id))
    )

    error_message = "Provide a valid AMI ID or null."
  }
}
