# confluent-governance-demo-modules

Reusable Terraform modules, GitHub workflows, and Claude Code skills for [confluent-governance-demo](https://github.com/lmeadors/confluent-governance-demo), a demonstration of how a governance team and domain teams share Confluent Cloud safely.

Released versions, with what each one changes, are listed under [releases](https://github.com/lmeadors/confluent-governance-demo-modules/releases). The design is in the live repo's [restructure plan](https://github.com/lmeadors/confluent-governance-demo/blob/master/restructure-plan.md).

**This is one person's demonstration, not a supported product, and it is not affiliated with Confluent.** You are welcome to use and change it under the [license](LICENSE). Before using it for anything real:

- **Read [the shortcuts](https://github.com/lmeadors/confluent-governance-demo#do-not-copy-these-shortcuts)** in the live repo, and what real life would do instead.
- **Add protection against deletion.** Nothing here sets `prevent_destroy`, because the demo deletes its environments on purpose. Renaming a topic, or changing a cluster's region, deletes the data.
- **Know what is tested.** The tests that run on every PR use mocks, so they show what a module asks for, not that Confluent accepts it. The live repo is the real test, and it runs after a release, not before.

## Modules

| Module                                               | Used by    | Creates                                                                              |
| ---------------------------------------------------- | ---------- | ------------------------------------------------------------------------------------ |
| [`platform`](platform/README.md)                     | governance | environment, Basic cluster, admin service account and its Kafka API key              |
| [`domain-access`](domain-access/README.md)           | governance | one domain's service account, ACLs, subject role bindings, read grants, and API keys |
| [`credential-handoff`](credential-handoff/README.md) | governance | encrypted SSM parameters holding what one domain needs in one environment            |
| [`topics`](topics/README.md)                         | domain     | its topics and their value schemas                                                   |

## Workflows

The live repo's pipeline, as [reusable workflows](https://docs.github.com/en/actions/how-tos/reuse-automations/reuse-workflows). Your repo keeps short files that say when to run them. They need `0.4.0` or later.

| Workflow                | Does                                                                                               |
| ----------------------- | -------------------------------------------------------------------------------------------------- |
| `plan.yml`              | plans a PR, one job for each team and environment, and posts the result as a comment               |
| `apply-environment.yml` | applies one environment, or destroys it if its `status.hcl` says down, in the order the teams need |
| `apply-team.yml`        | applies one team's units with that team's AWS role; `apply-environment.yml` calls it for each team |

```yaml
name: plan

on:
  pull_request:
    branches:
      - main

permissions:
  contents: read

concurrency:
  group: plan-${{ github.event.pull_request.number }}
  cancel-in-progress: true

jobs:
  teams:
    permissions:
      contents: read
      id-token: write # log in to AWS
      pull-requests: write # post the plan
    uses: lmeadors/confluent-governance-demo-modules/.github/workflows/plan.yml@<commit> # <version>
    with:
      role-prefix: arn:aws:iam::${{ vars.AWS_ACCOUNT_ID }}:role/governance-demo
      aws-region: us-west-2

  # Make this one the required check.
  plan:
    needs: teams
    if: always() && github.event.pull_request.head.repo.full_name == github.repository
    runs-on: ubuntu-latest
    permissions: {}
    steps:
      - run: test "$RESULT" = success
        env:
          RESULT: ${{ needs.teams.result }}
```

The live repo has the matching files for [development](https://github.com/lmeadors/confluent-governance-demo/blob/master/.github/workflows/apply.yml) and [production](https://github.com/lmeadors/confluent-governance-demo/blob/master/.github/workflows/apply-production.yml).

**Pin them to a commit, not a tag or branch.** They run with your AWS roles, including production's. Dependabot updates the commit when a new version is released. Read what changed before you merge: whoever controls this repo controls what those workflows do.

`plan.yml` also refuses a PR that:

- changes more than one team's files, where `schemas/<domain>/` belongs to that domain
- edits, renames, or deletes a published schema
- adds a schema whose file name, `version`, and namespace disagree: `schemas/orders/order_placed/value-1.2.0.avsc` has version `1.2.0` and namespace `orders.v1`
- gives production a newer module version than development
- removes a domain's access while it still has units

They expect the live repo's layout and setup:

- `governance/<environment>/` with a `status.hcl`, `domains/<domain>/<environment>/`, and `schemas/<domain>/<topic>/`, all in one repo. A domain can have one unit for all its topics in an environment, or a folder for each. With one repo for each team, only `apply-team.yml` carries over.
- AWS roles named `<role-prefix>-<team>-<environment>-plan` and `-apply`, as the live repo's [bootstrap](https://github.com/lmeadors/confluent-governance-demo/tree/master/bootstrap) creates.
- the Confluent Cloud API key in the SSM parameters `/governance/confluent_cloud_api_key` and `/governance/confluent_cloud_api_secret`
- a GitHub environment for each environment, protected **before** the first run
- `.terraform-version` and `.terragrunt-version` files

## Claude Code skills

This repo is also a [Claude Code](https://code.claude.com) plugin marketplace, so the skills are versioned with the modules they use.

| Skill       | Does                                                                    |
| ----------- | ----------------------------------------------------------------------- |
| `add-topic` | writes a domain's topic and schema, and opens a PR; it never applies it |

They need `0.2.0` or later. To use them, add this to your live repo's `.claude/settings.json`, with the same version as your modules:

```json
{
  "extraKnownMarketplaces": {
    "confluent-governance": {
      "source": { "source": "github", "repo": "lmeadors/confluent-governance-demo-modules", "ref": "<version>" }
    }
  },
  "enabledPlugins": { "confluent-governance@confluent-governance": true }
}
```

Then each person installs it once, from the live repo's directory:

```shell
claude plugin marketplace add lmeadors/confluent-governance-demo-modules#<version> --scope project
claude plugin install confluent-governance@confluent-governance --scope project
```

Dependabot does not update this version, so change it when you upgrade the modules.

The skills expect the live repo's layout: `governance/<environment>/<domain>-access/`, `domains/root.hcl`, `domains/<domain>/<environment>/`, and `schemas/<domain>/<topic>/`. They guide people but enforce nothing. The plan, your review, and Confluent's permissions do that.

## Versions

Releases are made with [gitty](https://github.com/lmeadors/gitty). Tags have no `v` prefix, and `VERSION` holds the current version. Pin a release in a module source:

```hcl
source = "git::https://github.com/lmeadors/confluent-governance-demo-modules.git//topics?ref=<version>"
```

**The newest minor version and the one before it get fixes.** Older tags stay, so nothing that pins them breaks, but they are not patched.

**Before `1.0.0`, any new `0.x` version may need changes on your side.** The release notes say so. Patches, such as `0.1.1`, will not.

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
