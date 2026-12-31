# domain-access

Gives one domain its access in one environment. Governance uses it once per domain and environment, after `platform`.

| Access             | How                                                                                                  |
|--------------------|------------------------------------------------------------------------------------------------------|
| its own topics     | ACLs on the prefix `<domain>.`: create, delete, describe, alter, read and change config, read, write |
| its own groups     | READ ACL on consumer groups starting with `<domain>.`                                                |
| its own schemas    | `ResourceOwner` on subjects matching `<domain>.*`                                                    |
| each granted topic | READ ACL on that one topic, and `DeveloperRead` on its `<topic>-value` subject                       |

It creates a service account for the domain, with one Kafka key and one schema registry key. Anything not listed above is refused by Confluent.

## The prefix

A domain owns every name that starts with `<domain>.`, such as `orders.order_placed`. Confluent only compares the start of the name, so the dot is what keeps `orders` out of `orders2.order_placed`.

The dot is fixed. If you change it in your own copy:

- **Use a separator that domain names cannot contain.** `-` is not safe here: names may contain hyphens, so `orders-` would also match everything a domain named `orders-eu` owns. For the same reason, do not allow dots in domain names.
- **Do not mix `.` and `_` as separators in one cluster.** Kafka treats them as the same character in metric names, and refuses to create `orders_placed` if `orders.placed` exists.
- **Change it everywhere:** `local.prefix` and the `read_grants` checks in this module, and the topic name in [`topics`](../topics/README.md).

## Usage

```hcl
terraform {
  source = "git::https://github.com/lmeadors/confluent-governance-demo-modules.git//domain-access?ref=<version>"
}

dependency "platform" {
  config_path = "../platform"
}

inputs = {
  domain              = "orders"
  environment         = "development"
  environment_id      = dependency.platform.outputs.environment_id
  kafka_cluster       = dependency.platform.outputs.kafka_cluster
  schema_registry     = dependency.platform.outputs.schema_registry
  admin_kafka_api_key = dependency.platform.outputs.admin_kafka_api_key

  read_grants = ["customers.customer"]
}
```

The caller configures the `confluent` provider with a Cloud API key.

## Inputs

| Name                  | Default  | Description                                                             |
|-----------------------|----------|-------------------------------------------------------------------------|
| `domain`              | required | domain name; no dots, so one domain cannot sit inside another's prefix  |
| `environment`         | required | environment name; part of the service account's name                    |
| `environment_id`      | required | from `platform`                                                         |
| `kafka_cluster`       | required | from `platform`                                                         |
| `schema_registry`     | required | from `platform`                                                         |
| `admin_kafka_api_key` | required | from `platform`; creates the ACLs and is never passed on to the domain  |
| `read_grants`         | `[]`     | full names of other domains' topics it may read; wildcards are rejected |

## Outputs

| Name                      | Description                  |
|---------------------------|------------------------------|
| `service_account_id`      | the domain's service account |
| `kafka_api_key`           | `id` and `secret`; sensitive |
| `schema_registry_api_key` | `id` and `secret`; sensitive |

Both secrets, and the admin key, are also stored in this module's Terraform state. Protect it, and never let a domain read it.

## Tests

```shell
terraform init -backend=false
terraform test
```

The tests mock the provider, so they need no credentials and create nothing. They cannot show that Confluent accepts the configuration.
