# Mocked: needs no credentials and creates nothing.
mock_provider "confluent" {}
mock_provider "aws" {}

variables {
  domain = "orders"
  topics = {
    order_placed = {
      schema = "{\"type\":\"record\",\"name\":\"OrderPlaced\",\"fields\":[{\"name\":\"id\",\"type\":\"string\"}]}"
    }
    order_status = {
      schema        = "{\"type\":\"record\",\"name\":\"OrderPlaced\",\"fields\":[{\"name\":\"id\",\"type\":\"string\"}]}"
      partitions    = 12
      config        = { "cleanup.policy" = "compact", "retention.ms" = "604800000" }
      compatibility = "FULL_TRANSITIVE"
    }
  }
}

run "names_everything_under_the_domain" {
  assert {
    condition     = output.topic_names == { order_placed = "orders.order_placed", order_status = "orders.order_status" }
    error_message = "Each topic name must start with the domain and a dot."
  }
  assert {
    condition     = output.subject_names == { order_placed = "orders.order_placed-value", order_status = "orders.order_status-value" }
    error_message = "Each subject must be its topic's value subject, which is what read grants cover."
  }
  assert {
    condition     = confluent_schema.value["order_placed"].format == "AVRO" && jsondecode(confluent_schema.value["order_placed"].schema).name == "OrderPlaced"
    error_message = "The schema must be registered as given, in Avro."
  }
}

run "applies_defaults_and_settings_to_each_topic" {
  assert {
    condition     = confluent_kafka_topic.this["order_placed"].partitions_count == 1
    error_message = "The default must be one partition."
  }
  assert {
    condition     = confluent_kafka_topic.this["order_status"].partitions_count == 12
    error_message = "The partition count must reach its topic."
  }
  assert {
    condition     = confluent_kafka_topic.this["order_status"].config["cleanup.policy"] == "compact"
    error_message = "The config must reach its topic."
  }
}

run "sets_compatibility_only_where_asked" {
  assert {
    condition     = keys(confluent_subject_config.value) == ["order_status"]
    error_message = "A topic that leaves out compatibility must keep the registry's default."
  }
  assert {
    condition     = confluent_subject_config.value["order_status"].compatibility_level == "FULL_TRANSITIVE" && confluent_subject_config.value["order_status"].subject_name == "orders.order_status-value"
    error_message = "The rule must reach the topic's value subject."
  }
}

run "rejects_too_many_partitions" {
  command = plan
  variables {
    topics = { "order_placed" = { schema = "{\"type\":\"record\",\"name\":\"OrderPlaced\",\"fields\":[{\"name\":\"id\",\"type\":\"string\"}]}", partitions = 13 } }
  }
  expect_failures = [var.topics]
}

run "rejects_zero_partitions" {
  command = plan
  variables {
    topics = { "order_placed" = { schema = "{\"type\":\"record\",\"name\":\"OrderPlaced\",\"fields\":[{\"name\":\"id\",\"type\":\"string\"}]}", partitions = 0 } }
  }
  expect_failures = [var.topics]
}

run "rejects_part_of_a_partition" {
  command = plan
  variables {
    topics = { "order_placed" = { schema = "{\"type\":\"record\",\"name\":\"OrderPlaced\",\"fields\":[{\"name\":\"id\",\"type\":\"string\"}]}", partitions = 1.5 } }
  }
  expect_failures = [var.topics]
}

run "rejects_long_retention" {
  command = plan
  variables {
    topics = { "order_placed" = { schema = "{\"type\":\"record\",\"name\":\"OrderPlaced\",\"fields\":[{\"name\":\"id\",\"type\":\"string\"}]}", config = { "retention.ms" = "604800001" } } }
  }
  expect_failures = [var.topics]
}

run "rejects_unlimited_retention" {
  command = plan
  variables {
    topics = { "order_placed" = { schema = "{\"type\":\"record\",\"name\":\"OrderPlaced\",\"fields\":[{\"name\":\"id\",\"type\":\"string\"}]}", config = { "retention.ms" = "-1" } } }
  }
  expect_failures = [var.topics]
}

run "rejects_retention_that_is_not_a_number" {
  command = plan
  variables {
    topics = { "order_placed" = { schema = "{\"type\":\"record\",\"name\":\"OrderPlaced\",\"fields\":[{\"name\":\"id\",\"type\":\"string\"}]}", config = { "retention.ms" = "7d" } } }
  }
  expect_failures = [var.topics]
}

run "rejects_an_unknown_compatibility" {
  command = plan
  variables {
    topics = { "order_placed" = { schema = "{\"type\":\"record\",\"name\":\"OrderPlaced\",\"fields\":[{\"name\":\"id\",\"type\":\"string\"}]}", compatibility = "full" } }
  }
  expect_failures = [var.topics]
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
    topics = { "customers.customer" = { schema = "{\"type\":\"record\",\"name\":\"OrderPlaced\",\"fields\":[{\"name\":\"id\",\"type\":\"string\"}]}", } }
  }
  expect_failures = [var.topics]
}

run "rejects_a_path_instead_of_a_schema" {
  command = plan
  variables {
    topics = { "order_placed" = { schema = "schema.avsc", } }
  }
  expect_failures = [var.topics]
}
