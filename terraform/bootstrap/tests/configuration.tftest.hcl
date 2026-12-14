mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "123456789012"
    }
  }

  mock_data "aws_region" {
    defaults = {
      region = "eu-north-1"
    }
  }
}

variables {
  project_name            = "ecommerce"
  environment             = "lab"
  aws_region              = "eu-north-1"
  aws_profile             = "ecommerce-lab"
  expected_aws_account_id = "123456789012"
  free_plan_confirmed     = true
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
    condition     = var.free_plan_confirmed == true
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

run "verify_authenticated_account" {
  command = plan

  assert {
    condition     = output.authenticated_account_matches
    error_message = "Bootstrap authenticated account verification failed."
  }
}

run "reject_authenticated_account_mismatch" {
  command = plan

  override_data {
    target = data.aws_caller_identity.current

    values = {
      account_id = "999999999999"
    }
  }

  expect_failures = [
    data.aws_caller_identity.current
  ]
}

run "verify_effective_region_and_profile" {
  command = plan

  assert {
    condition     = output.effective_aws_region == "eu-north-1"
    error_message = "Effective AWS region must be eu-north-1."
  }

  assert {
    condition     = output.authenticated_region_matches
    error_message = "Effective AWS region verification failed."
  }

  assert {
    condition     = output.configured_aws_profile == "ecommerce-lab"
    error_message = "Configured AWS profile must be ecommerce-lab."
  }
}

run "reject_effective_region_mismatch" {
  command = plan

  override_data {
    target = data.aws_region.current

    values = {
      region = "us-east-1"
    }
  }

  expect_failures = [
    data.aws_region.current
  ]
}




run "verify_provisioning_safety_gate" {
  command = plan

  assert {
    condition     = terraform_data.safety_gate.input.account_verified
    error_message = "Account verification failed."
  }

  assert {
    condition     = terraform_data.safety_gate.input.region_verified
    error_message = "Region verification failed."
  }

  assert {
    condition     = terraform_data.safety_gate.input.profile_verified
    error_message = "Profile verification failed."
  }
}

run "reject_unconfirmed_free_plan" {
  command = plan

  variables {
    free_plan_confirmed = false
  }

  expect_failures = [
    terraform_data.safety_gate
  ]
}

run "verify_state_bucket_security" {
  command = plan

  assert {
    condition     = aws_s3_bucket.terraform_state.bucket == local.state_bucket_name
    error_message = "State bucket name is incorrect."
  }

  assert {
    condition     = !aws_s3_bucket.terraform_state.force_destroy
    error_message = "Force destruction must be disabled."
  }

  assert {
    condition     = aws_s3_bucket_versioning.terraform_state.versioning_configuration[0].status == "Enabled"
    error_message = "State bucket versioning must be enabled."
  }

  assert {
    condition = alltrue([
      aws_s3_bucket_public_access_block.terraform_state.block_public_acls,
      aws_s3_bucket_public_access_block.terraform_state.block_public_policy,
      aws_s3_bucket_public_access_block.terraform_state.ignore_public_acls,
      aws_s3_bucket_public_access_block.terraform_state.restrict_public_buckets
    ])

    error_message = "All public access protections must be enabled."
  }

  assert {
    condition     = aws_s3_bucket_ownership_controls.terraform_state.rule[0].object_ownership == "BucketOwnerEnforced"
    error_message = "Bucket ownership must be enforced."
  }
}


