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

  mock_data "aws_ami" {
    defaults = {
      id = "ami-0123456789abcdef0"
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
  ubuntu_ami_id           = "ami-0123456789abcdef0"
}

run "verify_compute_capacity" {
  command = plan

  assert {
    condition = (
      output.compute_summary.total_instances == 6 &&
      output.compute_summary.kubernetes.instances == 3 &&
      output.compute_summary.postgresql.instances == 3
    )

    error_message = "Expected six EC2 instances."
  }

  assert {
    condition = (
      output.compute_summary.total_storage_gib == 210 &&
      output.compute_summary.kubernetes.total_storage == 90 &&
      output.compute_summary.postgresql.total_storage == 120
    )

    error_message = "EBS storage allocation is incorrect."
  }

  assert {
    condition = (
      output.compute_summary.kubernetes.data_volumes == 0 &&
      output.compute_summary.postgresql.data_volumes == 3
    )

    error_message = "Expected three dedicated database data volumes."
  }
}

run "verify_compute_security" {
  command = plan

  assert {
    condition = (
      !output.compute_summary.kubernetes.public_ip_enabled &&
      !output.compute_summary.postgresql.public_ip_enabled
    )

    error_message = "EC2 instances must not have public IP addresses."
  }

  assert {
    condition = (
      output.compute_summary.kubernetes.imdsv2_required &&
      output.compute_summary.postgresql.imdsv2_required
    )

    error_message = "IMDSv2 must be required."
  }
}

run "verify_compute_node_distribution" {
  command = plan

  assert {
    condition = length(toset([
      for node in output.ansible_nodes.kubernetes :
      node.availability_zone
    ])) == 3

    error_message = "Kubernetes must span three availability zones."
  }

  assert {
    condition = length(toset([
      for node in output.ansible_nodes.postgresql :
      node.availability_zone
    ])) == 3

    error_message = "PostgreSQL must span three availability zones."
  }
}
