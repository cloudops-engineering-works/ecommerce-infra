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

  vpc_cidr = "10.0.0.0/16"

  availability_zones = [
    "eu-north-1a",
    "eu-north-1b",
    "eu-north-1c"
  ]

  nat_gateway_mode = "regional"

  kubernetes = {
    instance_type = "m7i-flex.large"
    root_disk_gib = 30
  }

  postgresql = {
    instance_type = "t3.small"
    root_disk_gib = 20
    data_disk_gib = 20
  }
}

run "verify_infrastructure_summary" {
  command = plan

  assert {
    condition = (
      output.planned_infrastructure_summary.availability_zones == 3 &&
      output.planned_infrastructure_summary.total_subnets == 9 &&
      output.planned_infrastructure_summary.total_nodes == 6
    )

    error_message = "Infrastructure topology does not match the HA design."
  }

  assert {
    condition = (
      output.planned_infrastructure_summary.kubernetes_nodes == 3 &&
      output.planned_infrastructure_summary.postgresql_nodes == 3
    )

    error_message = "Cluster node counts are incorrect."
  }

  assert {
    condition = (
      output.planned_infrastructure_summary.total_storage_gib == 210
    )

    error_message = "Total EBS storage must be 210 GiB."
  }

  assert {
    condition = (
      output.planned_infrastructure_summary.ebs_encrypted &&
      output.planned_infrastructure_summary.ebs_volume_type == "gp3"
    )

    error_message = "EBS storage must use encrypted gp3 volumes."
  }

  assert {
    condition     = var.nat_gateway_mode == "regional"
    error_message = "Default NAT Gateway mode must be regional."
  }

  assert {
    condition     = var.free_plan_confirmed == true
    error_message = "Free Plan confirmation must remain false."
  }
}

run "verify_subnet_layout" {
  command = plan

  assert {
    condition = tomap(local.public_subnets) == tomap({
      "eu-north-1a" = "10.0.1.0/24"
      "eu-north-1b" = "10.0.2.0/24"
      "eu-north-1c" = "10.0.3.0/24"
    })

    error_message = "Public subnet layout is incorrect."
  }

  assert {
    condition = tomap(local.app_subnets) == tomap({
      "eu-north-1a" = "10.0.11.0/24"
      "eu-north-1b" = "10.0.12.0/24"
      "eu-north-1c" = "10.0.13.0/24"
    })

    error_message = "Application subnet layout is incorrect."
  }

  assert {
    condition = tomap(local.database_subnets) == tomap({
      "eu-north-1a" = "10.0.21.0/24"
      "eu-north-1b" = "10.0.22.0/24"
      "eu-north-1c" = "10.0.23.0/24"
    })

    error_message = "Database subnet layout is incorrect."
  }
}

run "verify_node_configuration" {
  command = plan

  assert {
    condition = alltrue([
      for name, node in local.kubernetes_nodes :
      node.instance_type == "m7i-flex.large" &&
      node.root_disk_gib == 30 &&
      node.private_ip == cidrhost(
        local.app_subnets[node.availability_zone], 10
      ) &&
      name == "k8s-${local.az_slots[node.availability_zone]}"
    ])

    error_message = "Kubernetes node configuration is incorrect."
  }

  assert {
    condition = alltrue([
      for name, node in local.postgresql_nodes :
      node.instance_type == "t3.small" &&
      node.root_disk_gib == 20 &&
      node.data_disk_gib == 20 &&
      node.private_ip == cidrhost(
        local.database_subnets[node.availability_zone], 10
      ) &&
      name == "db-${local.az_slots[node.availability_zone]}"
    ])

    error_message = "PostgreSQL node configuration is incorrect."
  }

  assert {
    condition = (
      length(distinct([
        for node in local.kubernetes_nodes :
        node.availability_zone
      ])) == 3 &&
      length(distinct([
        for node in local.postgresql_nodes :
        node.availability_zone
      ])) == 3
    )

    error_message = "Each cluster must span three Availability Zones."
  }
}

run "verify_stable_az_mapping" {
  command = plan

  variables {
    availability_zones = [
      "eu-north-1c",
      "eu-north-1a",
      "eu-north-1b"
    ]
  }

  assert {
    condition = (
      output.planned_network ==
      run.verify_subnet_layout.planned_network
    )

    error_message = "Reordering AZs changed the network layout."
  }

  assert {
    condition = (
      output.planned_kubernetes_nodes ==
      run.verify_node_configuration.planned_kubernetes_nodes &&
      output.planned_postgresql_nodes ==
      run.verify_node_configuration.planned_postgresql_nodes
    )

    error_message = "Reordering AZs changed node configuration."
  }
}

run "verify_service_ports" {
  command = plan

  assert {
    condition = (
      local.service_ports.http == 80 &&
      local.service_ports.https == 443 &&
      local.service_ports.traefik_nodeport == 30080 &&
      local.service_ports.kubernetes_api == 6443 &&
      local.service_ports.postgresql == 5432 &&
      local.service_ports.patroni_api == 8008
    )

    error_message = "Infrastructure service ports are incorrect."
  }
}

run "verify_common_tags" {
  command = plan

  variables {
    additional_tags = {
      Owner       = "CloudOps"
      Project     = "incorrect-project"
      Environment = "production"
    }
  }

  assert {
    condition = (
      output.common_tags["Owner"] == "CloudOps" &&
      output.common_tags["Project"] == "ecommerce" &&
      output.common_tags["Environment"] == "lab" &&
      output.common_tags["ManagedBy"] == "Terraform" &&
      output.common_tags["Purpose"] == "HomeLab" &&
      output.common_tags["Component"] == "Infrastructure"
    )

    error_message = "Common resource tags are incorrect."
  }
}

run "reject_invalid_vpc_cidr" {
  command = plan

  variables {
    vpc_cidr = "192.168.0.0/16"
  }

  expect_failures = [
    var.vpc_cidr
  ]
}

run "reject_missing_availability_zone" {
  command = plan

  variables {
    availability_zones = [
      "eu-north-1a",
      "eu-north-1b"
    ]
  }

  expect_failures = [
    var.availability_zones
  ]
}

run "reject_invalid_nat_mode" {
  command = plan

  variables {
    nat_gateway_mode = "invalid"
  }

  expect_failures = [
    var.nat_gateway_mode
  ]
}

run "reject_unapproved_kubernetes_instance" {
  command = plan

  variables {
    kubernetes = {
      instance_type = "m7i-flex.xlarge"
      root_disk_gib = 30
    }
  }

  expect_failures = [
    var.kubernetes
  ]
}

run "reject_unapproved_postgresql_storage" {
  command = plan

  variables {
    postgresql = {
      instance_type = "t3.small"
      root_disk_gib = 20
      data_disk_gib = 100
    }
  }

  expect_failures = [
    var.postgresql
  ]
}

run "verify_authenticated_account" {
  command = plan

  assert {
    condition     = output.authenticated_account_matches
    error_message = "Lab authenticated account verification failed."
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
