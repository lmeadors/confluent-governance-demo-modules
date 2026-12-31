# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Terraform modules, reusable GitHub workflows, and a Claude Code plugin, all released together under one version. The live repo, `confluent-governance-demo`, uses them. Its `restructure-plan.md` has the design.

## Commands

Run these in a module's directory. The tests mock the providers, so they need no credentials and create nothing.

```shell
terraform init -backend=false
terraform validate
terraform test
```

From the top directory: `terraform fmt -recursive`, and `actionlint` for the workflows, which CI does not check.

## Modules

- A module is a top-level directory with `.tf` files. CI finds them by that, and refuses one without tests.
- Take names, regions, prefixes, and limits as inputs. Never hardcode a domain or environment.
- Pin exact provider versions, and never configure a provider.
- Give every variable a description. Mark outputs that hold keys as sensitive.
- Before changing a resource, check whether it updates in place or is replaced. Replacing a cluster or topic deletes its data. Mocked tests do not show this: plan the change against a live environment, with `terragrunt plan --source`.

## Workflows

- `plan.yml`, `apply-environment.yml`, and `apply-team.yml` run in other repos, with their AWS roles. `github` and `vars` are the calling repo's.
- `pr-checks.yml` and `release-check.yml` are for this repo only.
- To test a change, point a PR in the live repo at the commit on your branch.

## Skills

- `plugins/confluent-governance/` is for people who use the modules. `.claude/skills/` is for maintainers of this repo.
- The plugin has no version of its own, on purpose: its version is the release's.

## Releases

Use the `release` skill. Pushed tags are permanent, so ask before pushing one. PR titles become the release notes.
