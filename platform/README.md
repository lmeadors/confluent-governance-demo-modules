# platform

Creates the shared platform for one environment. Governance uses it once per environment, before onboarding any domain.

- a Confluent Cloud environment, with Stream Governance Essentials
- a Basic, single-zone Kafka cluster on AWS
- an admin service account, limited to that cluster, and its Kafka API key

The admin key manages ACLs. **Never give it to a domain**; domains get their own scoped keys from `domain-access`. It is also stored in Terraform state, so protect the state.

**Not for production as it is.** Basic, single-zone clusters are cheap and suit a demo. Nothing prevents Terraform from deleting the cluster, which deletes every topic on it.

## Usage

```hcl
terraform {
  source = "git::https://github.com/lmeadors/confluent-governance-demo-modules.git//platform?ref=<version>"
}

inputs = {
  environment = "development"
  region      = "us-west-2"
}
```

The caller configures the `confluent` provider with a Cloud API key.

## Inputs

| Name           | Default  | Description                                                                |
| -------------- | -------- | -------------------------------------------------------------------------- |
| `environment`  | required | environment name; also prefixes the admin service account's name           |
| `region`       | required | AWS region for the cluster; changing it deletes the cluster and its topics |
| `cluster_name` | `main`   | display name of the cluster                                                |

## Outputs

| Name                  | Description                                                        |
| --------------------- | ------------------------------------------------------------------ |
| `environment_id`      | environment ID                                                     |
| `kafka_cluster`       | `id`, `api_version`, `kind`, `rest_endpoint`, `bootstrap_endpoint` |
| `schema_registry`     | `id`, `api_version`, `kind`, `rest_endpoint`, `resource_name`      |
| `admin_kafka_api_key` | `id` and `secret`; sensitive, for governance only                  |

## Tests

```shell
terraform init -backend=false
terraform test
```

The tests mock the provider, so they need no credentials and create nothing. They cannot show that Confluent accepts the configuration.
