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
  nat_gateway_mode        = "regional"
}

run "verify_regional_network" {
  command = plan

  assert {
    condition = (
      output.network_summary.availability_zones == 3 &&
      output.network_summary.public_subnets == 3 &&
      output.network_summary.app_subnets == 3 &&
      output.network_summary.database_subnets == 3
    )
    error_message = "Three-tier subnet layout is incorrect."
  }

  assert {
    condition = (
      output.network_summary.regional_nat_gateways == 1 &&
      output.network_summary.zonal_nat_gateways == 0 &&
      output.network_summary.elastic_ips == 0
    )
    error_message = "Regional NAT configuration is incorrect."
  }

  assert {
    condition = (
      output.network_summary.public_route_tables == 1 &&
      output.network_summary.app_route_tables == 1 &&
      output.network_summary.database_route_tables == 1 &&
      output.network_summary.s3_gateway_endpoints == 1
    )
    error_message = "Regional routing configuration is incorrect."
  }
}

run "verify_single_nat_network" {
  command = plan

  variables {
    nat_gateway_mode = "single"
  }

  assert {
    condition = (
      output.network_summary.regional_nat_gateways == 0 &&
      output.network_summary.zonal_nat_gateways == 1 &&
      output.network_summary.elastic_ips == 1
    )
    error_message = "Single NAT configuration is incorrect."
  }
}

run "verify_per_az_nat_network" {
  command = plan

  variables {
    nat_gateway_mode = "per_az"
  }

  assert {
    condition = (
      output.network_summary.regional_nat_gateways == 0 &&
      output.network_summary.zonal_nat_gateways == 3 &&
      output.network_summary.elastic_ips == 3 &&
      output.network_summary.app_route_tables == 3 &&
      output.network_summary.database_route_tables == 3
    )
    error_message = "Per-AZ NAT configuration is incorrect."
  }
}

run "verify_network_without_nat" {
  command = plan

  variables {
    nat_gateway_mode = "none"
  }

  assert {
    condition = (
      output.network_summary.regional_nat_gateways == 0 &&
      output.network_summary.zonal_nat_gateways == 0 &&
      output.network_summary.elastic_ips == 0 &&
      length(output.nat_gateway_ids) == 0
    )
    error_message = "NAT resources must be disabled."
  }
}
