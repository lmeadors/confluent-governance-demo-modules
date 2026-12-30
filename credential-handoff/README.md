# credential-handoff

Hands one domain what it needs to work in one environment, through AWS SSM Parameter Store. Governance uses it once per domain and environment, after `domain-access`.

It writes these encrypted parameters under `/domains/<domain>/<environment>/`:

| Parameter                                               | Used by                   |
|---------------------------------------------------------|---------------------------|
| `kafka_id`                                              | Terraform                 |
| `kafka_rest_endpoint`                                   | Terraform                 |
| `kafka_bootstrap_endpoint`                              | the domain's applications |
| `kafka_api_key`, `kafka_api_secret`                     | both                      |
| `schema_registry_id`                                    | Terraform                 |
| `schema_registry_rest_endpoint`                         | both                      |
| `schema_registry_api_key`, `schema_registry_api_secret` | both                      |

The names match the Confluent provider's arguments, except `kafka_bootstrap_endpoint`, which the provider does not use. IDs and endpoints are included because looking them up would need a Cloud API key, which domains never get.

## Who can read them

The parameters use the default `aws/ssm` key, which is free but does not restrict who can decrypt. **IAM permissions on the path are the only control**, so each domain's roles must be limited to `/domains/<domain>/`. This module does not create those roles; the live repo's bootstrap does.

The secrets are also stored in this module's Terraform state. Protect it, and never let a domain read it.

## Usage

```hcl
terraform {
  source = "git::https://github.com/lmeadors/confluent-governance-demo-modules.git//credential-handoff?ref=<version>"
}

dependency "platform" {
  config_path = "../platform"
}

dependency "access" {
  config_path = "../orders-access"
}

inputs = {
  domain                  = "orders"
  environment             = "development"
  kafka_cluster           = dependency.platform.outputs.kafka_cluster
  schema_registry         = dependency.platform.outputs.schema_registry
  kafka_api_key           = dependency.access.outputs.kafka_api_key
  schema_registry_api_key = dependency.access.outputs.schema_registry_api_key
}
```

The caller configures the `aws` provider, including its region.

## Inputs

| Name                      | Description                                        |
|---------------------------|----------------------------------------------------|
| `domain`                  | domain name                                        |
| `environment`             | environment name                                   |
| `kafka_cluster`           | from `platform`                                    |
| `schema_registry`         | from `platform`                                    |
| `kafka_api_key`           | from `domain-access`; never `platform`'s admin key |
| `schema_registry_api_key` | from `domain-access`                               |

All are required.

## Outputs

| Name              | Description                            |
|-------------------|----------------------------------------|
| `path`            | the SSM path that holds the parameters |
| `parameter_names` | full names of the parameters           |

## Tests

```shell
terraform init -backend=false
terraform test
```

The tests mock the provider, so they need no credentials and create nothing.
