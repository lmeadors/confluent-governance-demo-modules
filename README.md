# confluent-governance-demo-modules

Reusable Terraform modules for [confluent-governance-demo](https://github.com/lmeadors/confluent-governance-demo), a demonstration of how a governance team and domain teams share Confluent Cloud safely.

**The demo is still being built.** Released versions are listed under [tags](https://github.com/lmeadors/confluent-governance-demo-modules/tags). The design is in the live repo's [restructure plan](https://github.com/lmeadors/confluent-governance-demo/blob/master/restructure-plan.md).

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

### Making a release

From an up-to-date `main`, using gitty 1.12.0 or later:

```shell
gitty r
.github/scripts/check-release.sh 0.1.0
git push --atomic origin main 0.1/main 0.1/releases 0.1.0
```

To patch an older version, run `gitty r` from its `x.y/main` branch instead, and leave `main` out of the push.

**Run the check before pushing.** It confirms that the tag matches `VERSION` and is on the right release branch. CI repeats it, but only after the tag is public, and pushed tags cannot be moved or deleted. If CI finds a bad tag, do not use that version; release the next one.
