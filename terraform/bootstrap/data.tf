data "aws_caller_identity" "current" {
  lifecycle {
    postcondition {
      condition     = self.account_id == var.expected_aws_account_id
      error_message = "Authenticated AWS account does not match the expected bootstrap account."
    }
  }
}

data "aws_region" "current" {
  lifecycle {
    postcondition {
      condition = (
        self.region == var.aws_region &&
        self.region == "eu-north-1"
      )

      error_message = "Effective AWS provider region must be eu-north-1 and match the configured region."
    }
  }
}
