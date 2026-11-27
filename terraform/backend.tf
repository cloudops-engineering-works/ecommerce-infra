# The bucket name is supplied at init time (see backend.hcl.example),
# because a backend block cannot use variables.
terraform {
  backend "s3" {
    key          = "ecommerce/terraform.tfstate"
    region       = "ap-south-1"
    encrypt      = true
    use_lockfile = true
  }
}
