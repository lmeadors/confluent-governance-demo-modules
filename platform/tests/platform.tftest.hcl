# Mocked: needs no credentials and creates nothing.
mock_provider "confluent" {
  mock_resource "confluent_environment" {
    defaults = { id = "env-test" }
  }
  mock_resource "confluent_kafka_cluster" {
    defaults = {
      id          = "lkc-test"
      api_version = "cmk/v2"
      kind        = "Cluster"
      rbac_crn    = "crn://confluent.cloud/organization=test/environment=env-test/cloud-cluster=lkc-test"
    }
  }
  mock_resource "confluent_service_account" {
    defaults = {
      id          = "sa-test"
      api_version = "iam/v2"
      kind        = "ServiceAccount"
    }
  }
  mock_data "confluent_schema_registry_cluster" {
    defaults = { id = "lsrc-test" }
  }
}

variables {
  environment = "development"
  region      = "us-west-2"
}

run "stays_on_the_cheapest_tiers" {
  assert {
    condition     = length(confluent_kafka_cluster.this.basic) == 1
    error_message = "The cluster must be Basic."
  }
  assert {
    condition     = confluent_kafka_cluster.this.availability == "SINGLE_ZONE"
    error_message = "The cluster must be single zone."
  }
  assert {
    condition     = confluent_environment.this.stream_governance[0].package == "ESSENTIALS"
    error_message = "Stream Governance must use the Essentials package."
  }
}

run "uses_its_inputs" {
  variables {
    environment  = "production"
    region       = "eu-west-1"
    cluster_name = "shared"
  }

  assert {
    condition     = confluent_environment.this.display_name == "production"
    error_message = "The environment must be named after the environment input."
  }
  assert {
    condition     = confluent_kafka_cluster.this.region == "eu-west-1" && confluent_kafka_cluster.this.display_name == "shared"
    error_message = "The cluster must use the region and cluster_name inputs."
  }
  assert {
    condition     = confluent_service_account.admin.display_name == "production-platform-admin"
    error_message = "The service account name must include the environment, because it is unique across the organization."
  }
}

run "limits_the_admin_to_this_cluster" {
  assert {
    condition     = confluent_role_binding.admin.principal == "User:sa-test"
    error_message = "The role must be bound to the admin service account."
  }
  assert {
    condition     = confluent_role_binding.admin.role_name == "CloudClusterAdmin" && endswith(confluent_role_binding.admin.crn_pattern, "/cloud-cluster=lkc-test")
    error_message = "The admin role must cover only this cluster."
  }
  assert {
    condition     = confluent_api_key.admin.owner[0].id == "sa-test" && confluent_api_key.admin.managed_resource[0].id == "lkc-test"
    error_message = "The key must belong to the admin service account and work only on this cluster."
  }
  assert {
    condition     = output.environment_id == "env-test" && output.kafka_cluster.id == "lkc-test" && output.schema_registry.id == "lsrc-test"
    error_message = "The outputs must identify what was created."
  }
}

run "rejects_a_bad_environment_name" {
  command = plan

  variables {
    environment = "My Env"
  }

  expect_failures = [var.environment]
}
