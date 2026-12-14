resource "terraform_data" "safety_gate" {
  input = {
    account_verified = (
      data.aws_caller_identity.current.account_id ==
      var.expected_aws_account_id
    )

    region_verified = (
      data.aws_region.current.region == var.aws_region &&
      data.aws_region.current.region == "eu-north-1"
    )

    profile_verified = var.aws_profile == "ecommerce-lab"
  }

  lifecycle {
    precondition {
      condition     = var.free_plan_confirmed
      error_message = "Provisioning blocked. Run the AWS Free Plan preflight and explicitly confirm the result."
    }

    precondition {
      condition     = data.aws_caller_identity.current.account_id == var.expected_aws_account_id
      error_message = "Provisioning blocked. AWS account mismatch."
    }

    precondition {
      condition     = data.aws_region.current.region == "eu-north-1"
      error_message = "Provisioning blocked. AWS region must be eu-north-1."
    }

    precondition {
      condition     = var.aws_profile == "ecommerce-lab"
      error_message = "Provisioning blocked. AWS profile must be ecommerce-lab."
    }
  }
}
