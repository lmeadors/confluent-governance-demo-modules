output "environment_id" {
  description = "ID of the Confluent Cloud environment."
  value       = confluent_environment.this.id
}

output "kafka_cluster" {
  description = "Kafka cluster identifiers and endpoints."
  value = {
    id                 = confluent_kafka_cluster.this.id
    api_version        = confluent_kafka_cluster.this.api_version
    kind               = confluent_kafka_cluster.this.kind
    rest_endpoint      = confluent_kafka_cluster.this.rest_endpoint
    bootstrap_endpoint = confluent_kafka_cluster.this.bootstrap_endpoint
  }
}

output "schema_registry" {
  description = "Schema registry identifiers and endpoint. resource_name is the CRN that subject role bindings extend."
  value = {
    id            = data.confluent_schema_registry_cluster.this.id
    api_version   = data.confluent_schema_registry_cluster.this.api_version
    kind          = data.confluent_schema_registry_cluster.this.kind
    rest_endpoint = data.confluent_schema_registry_cluster.this.rest_endpoint
    resource_name = data.confluent_schema_registry_cluster.this.resource_name
  }
}

output "admin_kafka_api_key" {
  description = "Cluster admin key, for governance only. Never hand it to a domain."
  sensitive   = true
  value = {
    id     = confluent_api_key.admin.id
    secret = confluent_api_key.admin.secret
  }
}
