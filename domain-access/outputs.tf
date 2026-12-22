output "service_account_id" {
  description = "ID of the domain's service account."
  value       = confluent_service_account.this.id
}

output "kafka_api_key" {
  description = "The domain's Kafka key, limited to its prefix and read grants."
  sensitive   = true
  value = {
    id     = confluent_api_key.kafka.id
    secret = confluent_api_key.kafka.secret
  }
}

output "schema_registry_api_key" {
  description = "The domain's schema registry key, limited to its prefix and read grants."
  sensitive   = true
  value = {
    id     = confluent_api_key.schema_registry.id
    secret = confluent_api_key.schema_registry.secret
  }
}
