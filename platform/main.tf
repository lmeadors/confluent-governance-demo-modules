resource "confluent_environment" "this" {
  display_name = var.environment

  stream_governance {
    package = "ESSENTIALS"
  }
}

resource "confluent_kafka_cluster" "this" {
  display_name = var.cluster_name
  availability = "SINGLE_ZONE"
  cloud        = "AWS"
  region       = var.region
  basic {}

  environment {
    id = confluent_environment.this.id
  }
}

# Confluent creates the schema registry along with the environment's first cluster.
data "confluent_schema_registry_cluster" "this" {
  environment {
    id = confluent_environment.this.id
  }

  depends_on = [confluent_kafka_cluster.this]
}

# Governance uses this account to manage ACLs. Its key is never given to a domain.
resource "confluent_service_account" "admin" {
  display_name = "${var.environment}-platform-admin"
  description  = "Used by governance to manage ACLs on the ${var.environment} cluster. Do not delete."
}

resource "confluent_role_binding" "admin" {
  principal   = "User:${confluent_service_account.admin.id}"
  role_name   = "CloudClusterAdmin"
  crn_pattern = confluent_kafka_cluster.this.rbac_crn
}

resource "confluent_api_key" "admin" {
  display_name = "${var.environment}-platform-admin"
  description  = "Kafka key for managing ACLs on the ${var.environment} cluster"

  owner {
    id          = confluent_service_account.admin.id
    api_version = confluent_service_account.admin.api_version
    kind        = confluent_service_account.admin.kind
  }

  managed_resource {
    id          = confluent_kafka_cluster.this.id
    api_version = confluent_kafka_cluster.this.api_version
    kind        = confluent_kafka_cluster.this.kind

    environment {
      id = confluent_environment.this.id
    }
  }

  # The provider checks that a new key works, which needs the role to exist.
  depends_on = [confluent_role_binding.admin]
}
