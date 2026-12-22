variable "domain" {
  type        = string
  description = "Name of the domain, such as orders. The domain owns every topic, consumer group, and subject that starts with this name and a dot."

  # No dots: a domain named "orders.eu" would sit inside the prefix that "orders" owns.
  validation {
    condition     = can(regex("^[a-z][a-z0-9-]*$", var.domain))
    error_message = "Use lowercase letters, digits, and hyphens, starting with a letter. Dots are not allowed."
  }
}

variable "environment" {
  type        = string
  description = "Name of the environment, such as development. Part of the service account's name, which must be unique in the organization."

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]*$", var.environment))
    error_message = "Use lowercase letters, digits, and hyphens, starting with a letter."
  }
}

variable "environment_id" {
  type        = string
  description = "The platform module's environment_id output."
}

variable "kafka_cluster" {
  type = object({
    id            = string
    api_version   = string
    kind          = string
    rest_endpoint = string
  })
  description = "The platform module's kafka_cluster output."
}

variable "schema_registry" {
  type = object({
    id            = string
    api_version   = string
    kind          = string
    resource_name = string
  })
  description = "The platform module's schema_registry output."
}

variable "admin_kafka_api_key" {
  type = object({
    id     = string
    secret = string
  })
  sensitive   = true
  description = "The platform module's admin_kafka_api_key output. Used to create the ACLs, and never passed on to the domain."
}

variable "read_grants" {
  type        = set(string)
  default     = []
  description = "Full names of other domains' topics this domain may read, such as customers.customer. Each grant also covers the topic's value schema."

  # A literal ACL on "*" would match every topic, so only full topic names are allowed.
  validation {
    condition     = alltrue([for t in var.read_grants : can(regex("^[a-z][a-z0-9-]*\\.[a-zA-Z0-9._-]+$", t))])
    error_message = "Each grant must be one full topic name, <domain>.<topic>. Wildcards are not allowed."
  }

  validation {
    condition     = alltrue([for t in var.read_grants : !startswith(t, "${var.domain}.")])
    error_message = "A domain can already read its own topics, so grants must name another domain's."
  }
}
