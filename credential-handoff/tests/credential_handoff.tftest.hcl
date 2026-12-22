# Mocked: needs no credentials and creates nothing.
mock_provider "aws" {}

variables {
  domain      = "orders"
  environment = "development"
  kafka_cluster = {
    id                 = "lkc-test"
    rest_endpoint      = "https://kafka.test:443"
    bootstrap_endpoint = "SASL_SSL://kafka.test:9092"
  }
  schema_registry = {
    id            = "lsrc-test"
    rest_endpoint = "https://registry.test"
  }
  kafka_api_key = {
    id     = "kafka-key"
    secret = "kafka-secret"
  }
  schema_registry_api_key = {
    id     = "registry-key"
    secret = "registry-secret"
  }
}

run "writes_every_value_under_the_domains_path" {
  assert {
    condition = tomap({ for p in aws_ssm_parameter.this : p.name => nonsensitive(p.value) }) == tomap({
      "/domains/orders/development/kafka_id"                      = "lkc-test"
      "/domains/orders/development/kafka_rest_endpoint"           = "https://kafka.test:443"
      "/domains/orders/development/kafka_bootstrap_endpoint"      = "SASL_SSL://kafka.test:9092"
      "/domains/orders/development/kafka_api_key"                 = "kafka-key"
      "/domains/orders/development/kafka_api_secret"              = "kafka-secret"
      "/domains/orders/development/schema_registry_id"            = "lsrc-test"
      "/domains/orders/development/schema_registry_rest_endpoint" = "https://registry.test"
      "/domains/orders/development/schema_registry_api_key"       = "registry-key"
      "/domains/orders/development/schema_registry_api_secret"    = "registry-secret"
    })
    error_message = "Each value must be stored under its own name in the domain's path."
  }
  assert {
    condition     = output.path == "/domains/orders/development" && length(output.parameter_names) == 9
    error_message = "The outputs must describe what was written."
  }
}

run "encrypts_everything_for_free" {
  assert {
    condition     = alltrue([for p in aws_ssm_parameter.this : p.type == "SecureString"])
    error_message = "Every parameter must be encrypted."
  }
  assert {
    condition     = alltrue([for p in aws_ssm_parameter.this : p.tier == "Standard"])
    error_message = "Parameters must use the free Standard tier."
  }
}

run "rejects_a_slash_in_the_domain_name" {
  command = plan
  variables {
    domain = "orders/production"
  }
  expect_failures = [var.domain]
}

run "rejects_a_slash_in_the_environment_name" {
  command = plan
  variables {
    environment = "development/x"
  }
  expect_failures = [var.environment]
}
