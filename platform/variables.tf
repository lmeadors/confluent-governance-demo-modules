variable "environment" {
  type        = string
  description = "Name of the Confluent Cloud environment, such as development. Also prefixes the admin service account's name, which must be unique in the organization."

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]*$", var.environment))
    error_message = "Use lowercase letters, digits, and hyphens, starting with a letter."
  }
}

variable "region" {
  type        = string
  description = "AWS region for the Kafka cluster, such as us-west-2. Changing it replaces the cluster."
}

variable "cluster_name" {
  type        = string
  description = "Display name of the Kafka cluster."
  default     = "main"
}
