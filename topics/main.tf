# The caller's provider block supplies the cluster, registry, and scoped keys,
# so no credentials are stored in this module's state.

resource "confluent_kafka_topic" "this" {
  for_each = var.topics

  topic_name       = "${var.domain}.${each.key}"
  partitions_count = each.value.partitions
  config           = each.value.config
}

resource "confluent_schema" "value" {
  for_each = var.topics

  subject_name = "${var.domain}.${each.key}-value"
  format       = "AVRO"
  schema       = each.value.schema
}

# Refers to the schema so that this is destroyed first. The registry can drop the
# rule along with a subject's last schema, and destroying it again would fail.
resource "confluent_subject_config" "value" {
  for_each = { for name, topic in var.topics : name => topic if topic.compatibility != null }

  subject_name        = confluent_schema.value[each.key].subject_name
  compatibility_level = each.value.compatibility
}
