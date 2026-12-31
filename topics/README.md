# topics

Creates a domain's topics and their value schemas, from one map. Domain teams use it with only the scoped keys governance gave them.

Each topic is named `<domain>.<name>`, and its schema is registered under `<domain>.<name>-value`.

## Usage

```hcl
terraform {
  source = "git::https://github.com/lmeadors/confluent-governance-demo-modules.git//topics?ref=<version>"
}

inputs = {
  domain = "orders"
  topics = {
    order_placed = {
      schema        = file("${get_repo_root()}/schemas/orders/order_placed/value-1.0.0.avsc")
      partitions    = 3
      config        = { "retention.ms" = "86400000" }
      compatibility = "FULL_TRANSITIVE"
    }
  }
}
```

The caller configures the `confluent` provider with the domain's cluster, schema registry, and keys, read from the SSM parameters that `credential-handoff` writes. That is why this module also pins the `aws` provider, although it creates nothing in AWS.

A topic that needs its own state can have its own unit, with one entry in the map. List each topic in only one unit.

## Inputs

| Name     | Default  | Description                            |
| -------- | -------- | -------------------------------------- |
| `domain` | required | the domain that owns the topics        |
| `topics` | required | the topics, by name without the domain |

Each topic has:

| Name            | Default                | Description                                                                 |
| --------------- | ---------------------- | --------------------------------------------------------------------------- |
| `schema`        | required               | Avro schema, as text                                                        |
| `partitions`    | `1`                    | from 1 to 12; adding partitions later changes which partition a key maps to |
| `config`        | `{}`                   | topic settings; `retention.ms` can be at most 7 days                        |
| `compatibility` | the registry's default | which schema changes the registry allows; see below                         |

## Outputs

| Name            | Description                                |
| --------------- | ------------------------------------------ |
| `topic_names`   | each full topic name, by short name        |
| `subject_names` | each value schema's subject, by short name |

## Choosing a compatibility rule

The rule limits how the topic's owner can change its schema. It asks nothing of the topic's readers, but decides what they can count on:

| `compatibility`               | A reader that stays on an older schema version                     |
| ----------------------------- | ------------------------------------------------------------------ |
| left out, normally `BACKWARD` | may be unable to read newer records                                |
| `FORWARD_TRANSITIVE`          | can read newer records                                             |
| `FULL_TRANSITIVE`             | can read newer records, and newer versions can read all older ones |

**Use `FULL_TRANSITIVE` for any topic that other teams read.** Its owner can then add or remove only fields that have defaults. For any other change, create a new topic.

The rule applies from the next schema change. A change made in the same apply as the rule is checked against the old one.

## Changing a schema

Changing `schema` registers a new version and keeps the older ones. **Only move forward.** Going back to an earlier schema does not make it the latest again, so every later plan would show a change. To undo a change, publish the old fields as a new version.

## Changes that delete data

Terraform deletes the topic and its data if you remove it from the map. If you rename it, change `domain`, or lower `partitions`, it also creates a new, empty one. The plan says `will be destroyed` or `must be replaced`. This module does not set `prevent_destroy`, which Confluent recommends for production topics.

## Limits are guidance, not enforcement

The partition and retention limits, and the prefix, apply only to teams that use this module. A team could skip it and create a topic directly. Confluent still refuses anything outside the domain's prefix, because the keys do not allow it, but **nothing enforces the partition and retention limits**. In real life, a policy check in the pipeline would.

A topic outside the prefix passes `plan` and is refused only on `apply`.

## Tests

```shell
terraform init -backend=false
terraform test
```

The tests mock the providers, so they need no credentials and create nothing. They cannot show that Confluent accepts the configuration.
