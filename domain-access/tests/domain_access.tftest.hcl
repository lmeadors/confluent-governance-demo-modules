# Mocked: needs no credentials and creates nothing.
mock_provider "confluent" {
  mock_resource "confluent_service_account" {
    defaults = {
      id          = "sa-orders"
      api_version = "iam/v2"
      kind        = "ServiceAccount"
    }
  }
}

variables {
  domain         = "orders"
  environment    = "development"
  environment_id = "env-test"
  kafka_cluster = {
    id            = "lkc-test"
    api_version   = "cmk/v2"
    kind          = "Cluster"
    rest_endpoint = "https://kafka.test:443"
  }
  schema_registry = {
    id            = "lsrc-test"
    api_version   = "srcm/v3"
    kind          = "Cluster"
    resource_name = "crn://confluent.cloud/organization=test/environment=env-test/schema-registry=lsrc-test"
  }
  admin_kafka_api_key = {
    id     = "admin-key"
    secret = "admin-secret"
  }
}

run "owns_only_its_prefix" {
  assert {
    condition = toset(keys(confluent_kafka_acl.own_topics)) == toset([
      "CREATE", "DELETE", "DESCRIBE", "ALTER", "DESCRIBE_CONFIGS", "ALTER_CONFIGS", "READ", "WRITE",
    ])
    error_message = "The domain must get exactly the documented topic operations."
  }
  assert {
    condition = alltrue([
      for a in concat(values(confluent_kafka_acl.own_topics), [confluent_kafka_acl.own_groups]) :
      a.resource_name == "orders." && a.pattern_type == "PREFIXED" && a.principal == "User:sa-orders"
    ])
    error_message = "Own ACLs must cover the prefix, including its dot, for the domain's account only."
  }
  assert {
    condition = alltrue([
      for operation, a in confluent_kafka_acl.own_topics :
      a.resource_type == "TOPIC" && a.operation == operation && a.permission == "ALLOW"
    ])
    error_message = "Each own-topic ACL must allow its operation on topics."
  }
  assert {
    condition     = confluent_kafka_acl.own_groups.resource_type == "GROUP" && confluent_kafka_acl.own_groups.operation == "READ" && confluent_kafka_acl.own_groups.permission == "ALLOW"
    error_message = "The domain must be able to use its own consumer groups."
  }
  assert {
    condition     = confluent_role_binding.own_subjects.principal == "User:sa-orders" && confluent_role_binding.own_subjects.role_name == "ResourceOwner" && endswith(confluent_role_binding.own_subjects.crn_pattern, "/schema-registry=lsrc-test/subject=orders.*")
    error_message = "The domain must own only the subjects under its prefix."
  }
}

run "reads_nothing_else_by_default" {
  assert {
    condition     = length(confluent_kafka_acl.read_grants) == 0 && length(confluent_role_binding.read_grants) == 0
    error_message = "A domain must start with no access to other domains."
  }
}

run "grants_read_on_one_topic_and_its_schema" {
  variables {
    read_grants = ["customers.customer"]
  }

  assert {
    condition     = keys(confluent_kafka_acl.read_grants) == ["customers.customer"] && keys(confluent_role_binding.read_grants) == ["customers.customer"]
    error_message = "One grant must create one ACL and one role binding."
  }
  assert {
    condition = alltrue([
      for a in values(confluent_kafka_acl.read_grants) :
      a.resource_type == "TOPIC" && a.resource_name == "customers.customer" && a.pattern_type == "LITERAL" && a.operation == "READ" && a.permission == "ALLOW" && a.principal == "User:sa-orders"
    ])
    error_message = "A grant must be read-only and match exactly one topic."
  }
  assert {
    condition = alltrue([
      for b in values(confluent_role_binding.read_grants) :
      b.principal == "User:sa-orders" && b.role_name == "DeveloperRead" && endswith(b.crn_pattern, "/subject=customers.customer-value")
    ])
    error_message = "A grant must be read-only and match exactly one subject."
  }
}

run "names_the_account_uniquely" {
  assert {
    condition     = confluent_service_account.this.display_name == "development-orders"
    error_message = "The service account name must include the environment and domain, because it is unique across the organization."
  }
}

run "keys_belong_to_the_domain" {
  assert {
    condition     = confluent_api_key.kafka.owner[0].id == "sa-orders" && confluent_api_key.schema_registry.owner[0].id == "sa-orders"
    error_message = "Both keys must belong to the domain's service account."
  }
  assert {
    condition     = confluent_api_key.kafka.managed_resource[0].id == "lkc-test" && confluent_api_key.schema_registry.managed_resource[0].id == "lsrc-test"
    error_message = "Each key must work only on its own cluster."
  }
  assert {
    condition     = confluent_api_key.kafka.managed_resource[0].api_version == "cmk/v2" && confluent_api_key.schema_registry.managed_resource[0].api_version == "srcm/v3"
    error_message = "Each key must name its cluster's own API version."
  }
  assert {
    condition     = output.kafka_api_key.id == confluent_api_key.kafka.id && output.schema_registry_api_key.id == confluent_api_key.schema_registry.id
    error_message = "The outputs must return the domain's keys, not the admin key."
  }
}

run "rejects_a_dot_in_the_domain_name" {
  command = plan
  variables {
    domain = "orders.eu"
  }
  expect_failures = [var.domain]
}

run "rejects_a_bad_environment_name" {
  command = plan
  variables {
    environment = "My Env"
  }
  expect_failures = [var.environment]
}

run "rejects_a_wildcard_grant" {
  command = plan
  variables {
    read_grants = ["*"]
  }
  expect_failures = [var.read_grants]
}

run "rejects_a_whole_domain_grant" {
  command = plan
  variables {
    read_grants = ["customers.*"]
  }
  expect_failures = [var.read_grants]
}

run "rejects_a_grant_on_its_own_topic" {
  command = plan
  variables {
    read_grants = ["orders.order_placed"]
  }
  expect_failures = [var.read_grants]
}
