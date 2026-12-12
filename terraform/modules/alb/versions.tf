# This module uses the Cloudflare provider, which is not a HashiCorp provider,
# so its source must be declared here as well as in the root module
terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }

    cloudflare = {
      source = "cloudflare/cloudflare"
    }
  }
}
