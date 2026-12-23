output "topic_name" {
  description = "Full name of the topic, including its domain."
  value       = confluent_kafka_topic.this.topic_name
}

output "subject_name" {
  description = "Schema registry subject for the topic's values."
  value       = confluent_schema.value.subject_name
}
