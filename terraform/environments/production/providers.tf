
terraform {
  # 1.11 or later for S3 native state locking (use_lockfile)
  required_version = ">= 1.11.0"

  # State lives in the S3 bucket that terraform/bootstrap creates. The bucket
  # name contains the AWS account ID, so it comes from backend.hcl:
  #   terraform init -backend-config=backend.hcl
  backend "s3" {}

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }

    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 5.0"
    }

    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# Reads the API token from the CLOUDFLARE_API_TOKEN environment variable, so no
# secret is kept in the code. The token needs Zone Read and DNS Edit on the zone.
provider "cloudflare" {}
