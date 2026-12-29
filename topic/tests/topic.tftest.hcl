# Mocked: needs no credentials and creates nothing.
mock_provider "confluent" {}
mock_provider "aws" {}

variables {
  domain = "orders"
  name   = "order_placed"
  schema = "{\"type\":\"record\",\"name\":\"OrderPlaced\",\"fields\":[{\"name\":\"id\",\"type\":\"string\"}]}"
}

run "names_everything_under_the_domain" {
  assert {
    condition     = confluent_kafka_topic.this.topic_name == "orders.order_placed" && output.topic_name == "orders.order_placed"
    error_message = "The topic name must start with the domain and a dot."
  }
  assert {
    condition     = confluent_schema.value.subject_name == "orders.order_placed-value" && output.subject_name == "orders.order_placed-value"
    error_message = "The subject must be the topic's value subject, which is what read grants cover."
  }
  assert {
    condition     = confluent_schema.value.format == "AVRO" && jsondecode(confluent_schema.value.schema).name == "OrderPlaced"
    error_message = "The schema must be registered as given, in Avro."
  }
  assert {
    condition     = confluent_kafka_topic.this.partitions_count == 1
    error_message = "The default must be one partition."
  }
}

run "takes_partitions_and_config" {
  variables {
    partitions_count = 10
    config           = { "cleanup.policy" = "compact" }
  }
  assert {
    condition     = confluent_kafka_topic.this.partitions_count == 10
    error_message = "The partition count must reach the topic."
  }
  assert {
    condition     = confluent_kafka_topic.this.config["cleanup.policy"] == "compact"
    error_message = "The config must reach the topic."
  }
}

run "accepts_the_limits" {
  command = plan
  variables {
    partitions_count = 12
    config           = { "retention.ms" = "604800000" }
  }
}

run "rejects_too_many_partitions" {
  command = plan
  variables {
    partitions_count = 13
  }
  expect_failures = [var.partitions_count]
}

run "rejects_zero_partitions" {
  command = plan
  variables {
    partitions_count = 0
  }
  expect_failures = [var.partitions_count]
}

run "rejects_part_of_a_partition" {
  command = plan
  variables {
    partitions_count = 1.5
  }
  expect_failures = [var.partitions_count]
}

run "rejects_long_retention" {
  command = plan
  variables {
    config = { "retention.ms" = "604800001" }
  }
  expect_failures = [var.config]
}

run "rejects_unlimited_retention" {
  command = plan
  variables {
    config = { "retention.ms" = "-1" }
  }
  expect_failures = [var.config]
}

run "rejects_retention_that_is_not_a_number" {
  command = plan
  variables {
    config = { "retention.ms" = "7d" }
  }
  expect_failures = [var.config]
}

run "rejects_a_dot_in_the_domain_name" {
  command = plan
  variables {
    domain = "orders.eu"
  }
  expect_failures = [var.domain]
}

run "rejects_a_domain_in_the_name" {
  command = plan
  variables {
    name = "customers.customer"
  }
  expect_failures = [var.name]
}

run "rejects_a_path_instead_of_a_schema" {
  command = plan
  variables {
    schema = "schema.avsc"
  }
  expect_failures = [var.schema]
}
