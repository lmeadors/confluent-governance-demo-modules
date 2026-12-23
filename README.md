# confluent-governance-demo-modules

Reusable Terraform modules for [confluent-governance-demo](https://github.com/lmeadors/confluent-governance-demo), a demonstration of how a governance team and domain teams share Confluent Cloud safely.

**Under construction.** No modules have been released yet. The design is in the live repo's [restructure plan](https://github.com/lmeadors/confluent-governance-demo/blob/master/restructure-plan.md).

This is a demonstration, not production infrastructure. The live repo documents the shortcuts it takes and what real life would do instead.

## Modules

| Module                                               | Used by    | Creates                                                                              |
|------------------------------------------------------|------------|--------------------------------------------------------------------------------------|
| [`platform`](platform/README.md)                     | governance | environment, Basic cluster, admin service account and its Kafka API key              |
| [`domain-access`](domain-access/README.md)           | governance | one domain's service account, ACLs, subject role bindings, read grants, and API keys |
| [`credential-handoff`](credential-handoff/README.md) | governance | encrypted SSM parameters holding what one domain needs in one environment            |
| [`topic`](topic/README.md)                           | domain     | one topic and its value schema                                                       |

## Versions

Releases are made with [gitty](https://github.com/lmeadors/gitty). Tags have no `v` prefix, and `VERSION` holds the current version. Pin a release in a module source:

```hcl
source = "git::https://github.com/lmeadors/confluent-governance-demo-modules.git//topic?ref=0.1.0"
```

Older release lines are patched on their `x.y/main` branch, and fixes merge forward.
