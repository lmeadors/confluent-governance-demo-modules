locals {
  path = "/domains/${var.domain}/${var.environment}"

  # Named after the Confluent provider arguments the domain sets from them.
  # The bootstrap endpoint is for the domain's applications.
  parameters = {
    kafka_id                      = var.kafka_cluster.id
    kafka_rest_endpoint           = var.kafka_cluster.rest_endpoint
    kafka_bootstrap_endpoint      = var.kafka_cluster.bootstrap_endpoint
    kafka_api_key                 = var.kafka_api_key.id
    kafka_api_secret              = var.kafka_api_key.secret
    schema_registry_id            = var.schema_registry.id
    schema_registry_rest_endpoint = var.schema_registry.rest_endpoint
    schema_registry_api_key       = var.schema_registry_api_key.id
    schema_registry_api_secret    = var.schema_registry_api_key.secret
  }
}

# No key_id, so these use the free default key, aws/ssm. Anyone in the account
# who can read a parameter can decrypt it: IAM on the path is the only control.
resource "aws_ssm_parameter" "this" {
  for_each = local.parameters

  name        = "${local.path}/${each.key}"
  description = "Set by governance for the ${var.domain} domain in ${var.environment}"
  type        = "SecureString"
  tier        = "Standard"
  value       = each.value
}
