output "topic_names" {
  description = "Full name of each topic, including its domain, by its short name."
  value       = { for name, topic in confluent_kafka_topic.this : name => topic.topic_name }
}

output "subject_names" {
  description = "Schema registry subject for each topic's values, by the topic's short name."
  value       = { for name, schema in confluent_schema.value : name => schema.subject_name }
}
