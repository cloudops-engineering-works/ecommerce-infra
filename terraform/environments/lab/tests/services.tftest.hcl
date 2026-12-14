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

  mock_data "aws_ami" {
    defaults = {
      id = "ami-0123456789abcdef0"
    }
  }
}

variables {
  expected_aws_account_id = "123456789012"
  free_plan_confirmed     = true
  ubuntu_ami_id           = "ami-0123456789abcdef0"
}

run "verify_load_balancer_exposure" {
  command = plan

  assert {
    condition = (
      !output.load_balancer_summary.application.internal &&
      output.load_balancer_summary.api.internal &&
      output.load_balancer_summary.database.internal
    )
    error_message = "Only the application ALB may be public."
  }

  assert {
    condition = (
      output.load_balancer_summary.application.type == "application" &&
      output.load_balancer_summary.api.type == "network" &&
      output.load_balancer_summary.database.type == "network"
    )
    error_message = "Incorrect load balancer types."
  }
}

run "verify_load_balancer_targets" {
  command = plan

  assert {
    condition = alltrue([
      for lb in output.load_balancer_summary :
      lb.registered_targets == 3 && lb.subnet_count == 3
    ])
    error_message = "Each load balancer must span three AZs with three registered targets."
  }

  assert {
    condition = (
      output.load_balancer_summary.application.listener_port == 80 &&
      output.load_balancer_summary.application.target_port == 30080 &&
      output.load_balancer_summary.api.target_port == 6443 &&
      output.load_balancer_summary.database.target_port == 5432
    )
    error_message = "Incorrect load balancer port configuration."
  }
}

run "verify_backup_security" {
  command = plan

  assert {
    condition = (
      output.backup_summary.public_access_blocked &&
      output.backup_summary.versioning == "Enabled" &&
      !output.backup_summary.force_destroy
    )
    error_message = "Backup bucket security configuration is incorrect."
  }

  assert {
    condition     = output.postgresql_backup_prefix == "postgresql/"
    error_message = "Incorrect backup repository prefix."
  }
}
