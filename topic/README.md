# topic

Creates one topic and its value schema. Domain teams use it for each of their topics, with only the scoped keys governance gave them.

The module builds the topic's name as `<domain>.<name>`, and registers the schema under `<domain>.<name>-value`.

## Usage

```hcl
terraform {
  source = "git::https://github.com/lmeadors/confluent-governance-demo-modules.git//topic?ref=<version>"
}

inputs = {
  domain           = "orders"
  name             = "order_placed"
  schema           = file("schema.avsc")
  partitions_count = 3
  config           = { "retention.ms" = "86400000" }
}
```

The caller configures the `confluent` provider with the domain's cluster, schema registry, and keys, read from the SSM parameters that `credential-handoff` writes. That is why this module also pins the `aws` provider, although it creates nothing in AWS.

## Inputs

| Name               | Default  | Description                                                                 |
|--------------------|----------|-----------------------------------------------------------------------------|
| `domain`           | required | the domain that owns the topic                                              |
| `name`             | required | topic name without the domain                                               |
| `schema`           | required | Avro schema, as text                                                        |
| `partitions_count` | `1`      | from 1 to 12; adding partitions later changes which partition a key maps to |
| `config`           | `{}`     | topic settings; `retention.ms` can be at most 7 days                        |

## Outputs

| Name           | Description                |
|----------------|----------------------------|
| `topic_name`   | full topic name            |
| `subject_name` | the value schema's subject |

## Changes that delete data

Terraform deletes the topic and creates a new, empty one if you change its `domain` or `name`, or lower `partitions_count`. The plan says `must be replaced`. This module does not set `prevent_destroy`, which Confluent recommends for production topics.

## Limits are guidance, not enforcement

The partition and retention limits, and the prefix, apply only to teams that use this module. A team could skip it and create a topic directly. Confluent still refuses anything outside the domain's prefix, because the keys do not allow it, but **nothing enforces the partition and retention limits**. In real life, a policy check in the pipeline would.

A topic outside the prefix passes `plan` and is refused only on `apply`.

## Tests

```shell
terraform init -backend=false
terraform test
```

The tests mock the providers, so they need no credentials and create nothing. They cannot show that Confluent accepts the configuration.
