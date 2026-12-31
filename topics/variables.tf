variable "domain" {
  type        = string
  description = "Name of the domain that owns the topics, such as orders. Becomes their prefix."

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]*$", var.domain))
    error_message = "Use lowercase letters, digits, and hyphens, starting with a letter. Dots are not allowed."
  }
}

variable "topics" {
  type = map(object({
    schema        = string
    partitions    = optional(number, 1)
    config        = optional(map(string), {})
    compatibility = optional(string)
  }))
  description = "The domain's topics, by name without the domain, such as order_placed. The README describes each setting."

  validation {
    condition     = alltrue([for name in keys(var.topics) : can(regex("^[a-z][a-z0-9_-]*$", name))])
    error_message = "Topic names use lowercase letters, digits, underscores, and hyphens, starting with a letter. Leave out the domain; the module adds it."
  }

  validation {
    condition     = alltrue([for topic in var.topics : can(jsondecode(topic.schema))])
    error_message = "Each schema must be valid JSON. Pass the file's contents, not its path."
  }

  validation {
    condition     = alltrue([for topic in var.topics : topic.partitions >= 1 && topic.partitions <= 12 && floor(topic.partitions) == topic.partitions])
    error_message = "Use a whole number of partitions from 1 to 12."
  }

  # Also rejects -1, which means keep forever.
  validation {
    condition = alltrue([for topic in var.topics : try(
      tonumber(topic.config["retention.ms"]) > 0 && tonumber(topic.config["retention.ms"]) <= 604800000,
      !contains(keys(topic.config), "retention.ms"),
    )])
    error_message = "retention.ms must be from 1 to 604800000 (7 days)."
  }

  validation {
    condition = alltrue([for topic in var.topics : topic.compatibility == null ? true : contains(
      ["BACKWARD", "BACKWARD_TRANSITIVE", "FORWARD", "FORWARD_TRANSITIVE", "FULL", "FULL_TRANSITIVE", "NONE"],
      topic.compatibility,
    )])
    error_message = "compatibility must be BACKWARD, FORWARD, or FULL, each with or without _TRANSITIVE, or NONE."
  }
}
