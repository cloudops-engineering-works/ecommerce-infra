# Creates the S3 bucket that stores the production Terraform state.
# Run once, before the first apply in environments/production. Its own state is
# tiny and stays local (terraform.tfstate here, ignored by git).
terraform {
  required_version = ">= 1.11.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}
