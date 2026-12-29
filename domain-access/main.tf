locals {
  # The dot matters: without it, "orders" would also match "orders2".
  prefix    = "${var.domain}."
  principal = "User:${confluent_service_account.this.id}"
}

resource "confluent_service_account" "this" {
  display_name = "${var.environment}-${var.domain}"
  description  = "Used by the ${var.domain} domain in ${var.environment}. Managed by governance."
}

# What the domain owns: everything under its prefix.

resource "confluent_kafka_acl" "own_topics" {
  for_each = toset([
    "CREATE", "DELETE", "DESCRIBE", "ALTER",
    "DESCRIBE_CONFIGS", "ALTER_CONFIGS",
    "READ", "WRITE",
  ])

  resource_type = "TOPIC"
  resource_name = local.prefix
  pattern_type  = "PREFIXED"
  principal     = local.principal
  host          = "*"
  operation     = each.key
  permission    = "ALLOW"

  rest_endpoint = var.kafka_cluster.rest_endpoint
  kafka_cluster {
    id = var.kafka_cluster.id
  }
  credentials {
    key    = var.admin_kafka_api_key.id
    secret = var.admin_kafka_api_key.secret
  }
}

resource "confluent_kafka_acl" "own_groups" {
  resource_type = "GROUP"
  resource_name = local.prefix
  pattern_type  = "PREFIXED"
  principal     = local.principal
  host          = "*"
  operation     = "READ"
  permission    = "ALLOW"

  rest_endpoint = var.kafka_cluster.rest_endpoint
  kafka_cluster {
    id = var.kafka_cluster.id
  }
  credentials {
    key    = var.admin_kafka_api_key.id
    secret = var.admin_kafka_api_key.secret
  }
}

resource "confluent_role_binding" "own_subjects" {
  principal   = local.principal
  role_name   = "ResourceOwner"
  crn_pattern = "${var.schema_registry.resource_name}/subject=${local.prefix}*"
}

# What other domains share with it: one topic and its value schema per grant.

resource "confluent_kafka_acl" "read_grants" {
  for_each = var.read_grants

  resource_type = "TOPIC"
  resource_name = each.key
  pattern_type  = "LITERAL"
  principal     = local.principal
  host          = "*"
  operation     = "READ"
  permission    = "ALLOW"

  rest_endpoint = var.kafka_cluster.rest_endpoint
  kafka_cluster {
    id = var.kafka_cluster.id
  }
  credentials {
    key    = var.admin_kafka_api_key.id
    secret = var.admin_kafka_api_key.secret
  }
}

resource "confluent_role_binding" "read_grants" {
  for_each = var.read_grants

  principal   = local.principal
  role_name   = "DeveloperRead"
  crn_pattern = "${var.schema_registry.resource_name}/subject=${each.key}-value"
}

# The domain's own keys. Each works on one cluster only.

resource "confluent_api_key" "kafka" {
  display_name = "${var.environment}-${var.domain}-kafka"
  description  = "Kafka key for the ${var.domain} domain in ${var.environment}"

  owner {
    id          = confluent_service_account.this.id
    api_version = confluent_service_account.this.api_version
    kind        = confluent_service_account.this.kind
  }

  managed_resource {
    id          = var.kafka_cluster.id
    api_version = var.kafka_cluster.api_version
    kind        = var.kafka_cluster.kind

    environment {
      id = var.environment_id
    }
  }

  # The provider checks that a new key works, so grant access first.
  depends_on = [
    confluent_kafka_acl.own_topics,
    confluent_kafka_acl.own_groups,
  ]
}

resource "confluent_api_key" "schema_registry" {
  display_name = "${var.environment}-${var.domain}-schema-registry"
  description  = "Schema registry key for the ${var.domain} domain in ${var.environment}"

  owner {
    id          = confluent_service_account.this.id
    api_version = confluent_service_account.this.api_version
    kind        = confluent_service_account.this.kind
  }

  managed_resource {
    id          = var.schema_registry.id
    api_version = var.schema_registry.api_version
    kind        = var.schema_registry.kind

    environment {
      id = var.environment_id
    }
  }

  depends_on = [confluent_role_binding.own_subjects]
}
