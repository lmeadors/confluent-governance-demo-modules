variable "domain" {
  type        = string
  description = "Name of the domain that owns the topic, such as orders. Becomes the topic's prefix."

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]*$", var.domain))
    error_message = "Use lowercase letters, digits, and hyphens, starting with a letter. Dots are not allowed."
  }
}

variable "name" {
  type        = string
  description = "Name of the topic without its domain, such as order_placed."

  validation {
    condition     = can(regex("^[a-z][a-z0-9_-]*$", var.name))
    error_message = "Use lowercase letters, digits, underscores, and hyphens, starting with a letter. Leave out the domain; the module adds it."
  }
}

variable "schema" {
  type        = string
  description = "Avro schema for the topic's values, as text, such as file(\"schema.avsc\")."

  validation {
    condition     = can(jsondecode(var.schema))
    error_message = "The schema must be valid JSON. Pass the file's contents, not its path."
  }
}

variable "partitions_count" {
  type        = number
  default     = 1
  description = "Number of partitions, from 1 to 12."

  validation {
    condition     = var.partitions_count >= 1 && var.partitions_count <= 12 && floor(var.partitions_count) == var.partitions_count
    error_message = "Use a whole number of partitions from 1 to 12."
  }
}

variable "config" {
  type        = map(string)
  default     = {}
  description = "Topic settings, such as { \"cleanup.policy\" = \"compact\" }. retention.ms can be at most 7 days."

  # Also rejects -1, which means keep forever.
  validation {
    condition = try(
      tonumber(var.config["retention.ms"]) > 0 && tonumber(var.config["retention.ms"]) <= 604800000,
      !contains(keys(var.config), "retention.ms"),
    )
    error_message = "retention.ms must be from 1 to 604800000 (7 days)."
  }
}
