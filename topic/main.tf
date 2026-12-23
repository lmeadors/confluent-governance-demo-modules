locals {
  topic_name = "${var.domain}.${var.name}"
}

# The caller's provider block supplies the cluster, registry, and scoped keys,
# so no credentials are stored in this module's state.

resource "confluent_kafka_topic" "this" {
  topic_name       = local.topic_name
  partitions_count = var.partitions_count
  config           = var.config
}

resource "confluent_schema" "value" {
  subject_name = "${local.topic_name}-value"
  format       = "AVRO"
  schema       = var.schema
}
