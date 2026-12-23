variable "domain" {
  type        = string
  description = "Name of the domain, such as orders."

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]*$", var.domain))
    error_message = "Use lowercase letters, digits, and hyphens, starting with a letter."
  }
}

variable "environment" {
  type        = string
  description = "Name of the environment, such as development."

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]*$", var.environment))
    error_message = "Use lowercase letters, digits, and hyphens, starting with a letter."
  }
}

variable "kafka_cluster" {
  type = object({
    id                 = string
    rest_endpoint      = string
    bootstrap_endpoint = string
  })
  description = "The platform module's kafka_cluster output."
}

variable "schema_registry" {
  type = object({
    id            = string
    rest_endpoint = string
  })
  description = "The platform module's schema_registry output."
}

variable "kafka_api_key" {
  type = object({
    id     = string
    secret = string
  })
  sensitive   = true
  description = "The domain-access module's kafka_api_key output. Never the platform module's admin key."
}

variable "schema_registry_api_key" {
  type = object({
    id     = string
    secret = string
  })
  sensitive   = true
  description = "The domain-access module's schema_registry_api_key output."
}
