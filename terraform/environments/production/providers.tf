
terraform {
  required_version = ">= 1.9.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }

    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# Reads the API token from the CLOUDFLARE_API_TOKEN environment variable, so no
# secret is kept in the code. The token needs Zone Read and DNS Edit on the zone.
provider "cloudflare" {}
