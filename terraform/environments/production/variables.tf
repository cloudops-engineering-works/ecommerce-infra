
variable "aws_region" {
  description = "AWS region where the infrastructure will be deployed"
  type        = string
  default     = "ap-south-1"
}


variable "ami_id" {
  description = "AMI for all EC2 instances. Leave null to use the latest Ubuntu 24.04 LTS AMI from Canonical"
  type        = string
  default     = null
}

variable "ssh_public_key" {
  description = "Public SSH key Ansible logs in with, through SSM (for example the contents of ~/.ssh/ecommerce-ansible.pub)"
  type        = string

  validation {
    condition     = can(regex("^(ssh-ed25519|ssh-rsa|ecdsa-sha2-nistp256) ", var.ssh_public_key))
    error_message = "ssh_public_key must be an OpenSSH public key, starting with ssh-ed25519, ssh-rsa or ecdsa-sha2-nistp256."
  }
}

variable "ingress_node_port" {
  description = "NodePort the ingress controller listens on; the ALB forwards all traffic there"
  type        = number
  default     = 30080
}

variable "domain_name" {
  description = "Your domain, managed in Cloudflare (for example example.com)"
  type        = string
}

variable "subdomains" {
  description = "First-level subdomains pointed at the ALB"
  type        = list(string)
  default     = ["shop", "shop-staging", "argocd", "grafana"]
}

variable "cloudflare_proxied" {
  description = "Send visitors through Cloudflare's proxy (requires SSL/TLS mode Full (strict) on the zone)"
  type        = bool
  default     = true
}

variable "ssh_private_key_path" {
  description = "Path on your machine to the private key matching ssh_public_key, written into the Ansible inventory"
  type        = string
  default     = "~/.ssh/ecommerce-ansible"
}
