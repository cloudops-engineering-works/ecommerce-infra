variable "aws_account_id" {
  description = "The 12-digit account ID shown in AWS Settings for the Stockholm project."
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.aws_account_id))
    error_message = "Enter the 12-digit AWS project account ID."
  }
}

variable "free_plan_confirmed" {
  description = "Set true for a plan after verifying that AWS Settings shows Current plan: Free and a positive credit balance."
  type        = bool
  default     = false
}

variable "ssh_public_key" {
  description = "OpenSSH public key used by Ansible over AWS Systems Manager. Only the public key belongs here."
  type        = string

  validation {
    condition     = can(regex("^ssh-ed25519 [A-Za-z0-9+/=]+( .*)?$", trimspace(var.ssh_public_key)))
    error_message = "Provide an OpenSSH Ed25519 public key."
  }
}

variable "ssh_private_key_path" {
  description = "Controller-side path to the matching private key for Ansible."
  type        = string
  default     = "~/.ssh/ecommerce-demo"
}
