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

  mock_data "aws_partition" {
    defaults = {
      partition = "aws"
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
}

run "verify_security_groups" {
  command = plan

  assert {
    condition = (
      output.security_summary.security_groups == 5 &&
      output.security_summary.public_ingress_rules == 2
    )
    error_message = "Security group configuration is incorrect."
  }

  assert {
    condition = (
      toset(output.security_summary.public_ingress_ports) ==
      toset(["80", "443"])
    )
    error_message = "Only HTTP and HTTPS may be publicly accessible."
  }

  assert {
    condition = (
      output.security_summary.internal_connections == 7 &&
      output.security_summary.external_egress_rules == 4
    )
    error_message = "Internal traffic configuration is incorrect."
  }

  assert {
    condition = (
      toset([
        for port in output.security_summary.postgresql_peer_ports :
        tonumber(port)
      ]) == toset([5432, 8008, 2379, 2380])
    )
    error_message = "PostgreSQL HA peer ports are incorrect."
  }
}

run "verify_iam_configuration" {
  command = plan

  assert {
    condition = (
      output.iam_summary.roles == 2 &&
      output.iam_summary.instance_profiles == 2 &&
      output.iam_summary.ssm_attachments == 2
    )
    error_message = "EC2 IAM configuration is incorrect."
  }

  assert {
    condition = (
      toset(keys(output.instance_profile_names)) ==
      toset(["kubernetes", "postgresql"])
    )
    error_message = "Expected instance profiles are missing."
  }
}
