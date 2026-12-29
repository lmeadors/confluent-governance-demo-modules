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

## Claude Code skills

This repo is also a [Claude Code](https://code.claude.com) plugin marketplace, so the skills are versioned with the modules they use.

| Skill       | Does                                                                   |
|-------------|------------------------------------------------------------------------|
| `add-topic` | writes a domain's topic and schema, and opens a PR; it never applies it |

They need `0.2.0` or later. To use them, add this to your live repo's `.claude/settings.json`, with the same version as your modules:

```json
{
  "extraKnownMarketplaces": {
    "confluent-governance": {
      "source": { "source": "github", "repo": "lmeadors/confluent-governance-demo-modules", "ref": "0.2.0" }
    }
  },
  "enabledPlugins": { "confluent-governance@confluent-governance": true }
}
```

Then each person installs it once, from the live repo's directory:

```shell
claude plugin marketplace add lmeadors/confluent-governance-demo-modules#0.2.0 --scope project
claude plugin install confluent-governance@confluent-governance --scope project
```

Dependabot does not update this version, so change it when you upgrade the modules.

The skills expect the live repo's layout: `governance/<environment>/<domain>-access/`, `domains/root.hcl`, and `domains/<domain>/<environment>/<topic>/`. They guide people but enforce nothing. The plan, your review, and Confluent's permissions do that.

## Versions

Releases are made with [gitty](https://github.com/lmeadors/gitty). Tags have no `v` prefix, and `VERSION` holds the current version. Pin a release in a module source:

```hcl
source = "git::https://github.com/lmeadors/confluent-governance-demo-modules.git//topic?ref=0.1.0"
```

Older release lines are patched on their `x.y/main` branch, and fixes merge forward.

### Staying up to date

**Turn on Dependabot in any repo that uses these modules.** A pinned version never changes by itself, so without it you will miss fixes. Dependabot reads the `source` lines in Terragrunt units and opens a PR when a new version is tagged:

```yaml
version: 2
updates:
  - package-ecosystem: terraform
    directories:
      - "/domains/orders/development/*"
    schedule:
      interval: weekly
    groups:
      orders-development:
        group-by: dependency-name
```

Use one entry for each team and environment. Each then gets its own PR, with its own plan, and production can wait until development has proven the new version. The live repo's [`dependabot.yml`](https://github.com/lmeadors/confluent-governance-demo/blob/master/.github/dependabot.yml) is a full example.

This repo uses Dependabot too, for provider versions and GitHub Actions. Provider updates reach you as a new release of the modules.

### Making a release

In [Claude Code](https://code.claude.com), from this repo, ask for a release or type `/release`. To patch an older version, use `/release 0.1`. It shows what is in the release and asks before publishing.

To do it by hand, switch to an up-to-date `main`, or to the older version's `x.y/main`. With gitty 1.12.0 or later:

```shell
bash <(git show origin/main:.github/scripts/prepare-release.sh)
```

This makes the release locally, checks it, and prints the command that publishes it.

**Pushing is permanent.** The check confirms that the tag matches `VERSION` and is on the right release branch. CI repeats it, but only after the tag is public, and pushed tags cannot be moved or deleted. If CI finds a bad tag, do not use that version; release the next one.

When the check passes, CI creates the GitHub release, with notes listing the merged PRs. PR titles become the release notes, so write them for the people who use the modules.
