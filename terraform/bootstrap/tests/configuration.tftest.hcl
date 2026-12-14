mock_provider "aws" {}

variables {
  project_name            = "ecommerce"
  environment             = "lab"
  aws_region              = "eu-north-1"
  aws_profile             = "ecommerce-lab"
  expected_aws_account_id = "123456789012"
  free_plan_confirmed     = false
  additional_tags         = {}
}

run "verify_bootstrap_configuration" {
  command = plan

  assert {
    condition     = local.name_prefix == "ecommerce-lab"
    error_message = "Bootstrap naming prefix is incorrect."
  }

  assert {
    condition = (
      output.state_bucket_name ==
      "ecommerce-lab-tfstate-123456789012-eu-north-1"
    )

    error_message = "Terraform state bucket name is incorrect."
  }

  assert {
    condition     = output.state_key == "lab/terraform.tfstate"
    error_message = "Terraform state object key is incorrect."
  }

  assert {
    condition     = output.aws_region == "eu-north-1"
    error_message = "Bootstrap region is incorrect."
  }

  assert {
    condition     = output.common_tags["Component"] == "TerraformState"
    error_message = "Bootstrap component tag is incorrect."
  }

  assert {
    condition     = var.free_plan_confirmed == false
    error_message = "Free Plan confirmation must remain false."
  }
}

run "verify_additional_tags" {
  command = plan

  variables {
    additional_tags = {
      Owner       = "CloudOps"
      Project     = "incorrect-project"
      Environment = "production"
    }
  }

  assert {
    condition     = output.common_tags["Owner"] == "CloudOps"
    error_message = "Additional Owner tag was not preserved."
  }

  assert {
    condition     = output.common_tags["Project"] == "ecommerce"
    error_message = "Standard Project tag was overridden."
  }

  assert {
    condition     = output.common_tags["Environment"] == "lab"
    error_message = "Standard Environment tag was overridden."
  }
}

run "reject_invalid_region" {
  command = plan

  variables {
    aws_region = "us-east-1"
  }

  expect_failures = [
    var.aws_region
  ]
}

run "reject_invalid_account_id" {
  command = plan

  variables {
    expected_aws_account_id = "12345"
  }

  expect_failures = [
    var.expected_aws_account_id
  ]
}

run "reject_invalid_environment" {
  command = plan

  variables {
    environment = "production"
  }

  expect_failures = [
    var.environment
  ]
}

run "reject_invalid_profile" {
  command = plan

  variables {
    aws_profile = "default"
  }

  expect_failures = [
    var.aws_profile
  ]
}

run "reject_invalid_project_name" {
  command = plan

  variables {
    project_name = "Ecommerce_Project"
  }

  expect_failures = [
    var.project_name
  ]
}
