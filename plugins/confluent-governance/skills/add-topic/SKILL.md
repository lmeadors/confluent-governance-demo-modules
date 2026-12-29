---
name: add-topic
description: Add a Kafka topic and its Avro schema for one domain, in a live repo that uses confluent-governance-demo-modules, and open a pull request for it. Use when someone asks to add, create, or set up a topic, event stream, or topic schema for a domain such as orders or customers.
---

# Add a topic

Write one topic unit and open a PR. The PR's plan and a person's review decide what happens next.

**Never** apply, destroy, or merge. Never read SSM parameters or Terraform state, which hold keys. Never change more than one team's directory in a PR.

## 1. Check the repo

- `domains/root.hcl` must exist. If not, this repo does not use the expected layout: say so and stop.
- `governance/<environment>/<domain>-access/` must exist. If not, governance has to onboard the domain first, in its own PR: say so and stop.
- If the topic's directory already exists, this is a change, not a new topic: say so and stop.

## 2. Find out what is needed

Ask for whatever the request leaves out, all at once:

- **domain** and **topic name**. The full name is `<domain>.<topic>`. The dot marks the owner and Confluent enforces it; underscores only separate words, as in `orders.order_placed`.
- **events or state**. Events (`order_placed`) keep every message for a while. State (`customer`) keeps the latest message for each key.
- **the message key**, such as `order_id`
- **fields and types**. Do not invent fields. If you suggest some, label them as suggestions and get a yes.
- **environment**. Use `development` unless told otherwise. If the topic is not in development yet, recommend starting there.

If a field looks like personal data, such as an email address, point it out before going on.

## 3. Find the module version

Copy the `source` line from another unit in the same domain and environment, or else from any unit in that environment, and change only the module name to `topic`. Do not pick a newer version: upgrades are separate PRs.

Then read the `topic` module's README **at that version**, for its inputs and limits:
`https://raw.githubusercontent.com/<owner>/<modules repo>/<ref>/topic/README.md`

If it disagrees with this skill, follow the README.

## 4. Write the unit

Create `domains/<domain>/<environment>/<topic, with - for _>/`. Match the existing units, or use this:

```hcl
include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "git::https://github.com/lmeadors/confluent-governance-demo-modules.git//topic?ref=<version>"
}

# Creates orders.order_placed.
inputs = {
  name             = "order_placed"
  schema           = file("schema.avsc")
  partitions_count = 1

  # Events, kept for 7 days.
  config = { "retention.ms" = "604800000" }
}
```

- `name` leaves out the domain, which `root.hcl` supplies.
- For state, use `config = { "cleanup.policy" = "compact" }`.
- Use 1 partition unless asked for more. Partitions can cost money, cannot be reduced later, and adding them changes which partition a key goes to.

In `schema.avsc`: a record named in PascalCase, the domain as `namespace`, a `doc` that says what one message means and names its key, snake_case fields, and `timestamp-millis` for times.

## 5. Keep it up to date

If `.github/dependabot.yml` does not cover `/domains/<domain>/<environment>/*`, add an entry like the ones for other domains. Give each domain its own entry, so no PR crosses teams.

## 6. Check, then open the PR

1. Run `terragrunt hcl fmt` on the unit, and check that `schema.avsc` is valid JSON.
2. Branch from an up-to-date default branch, and commit only these files.
3. Open the PR. Give the full topic name, whether it holds events or state, its key, and its partitions. Read `governance/<environment>/status.hcl` and say plainly whether merging creates the topic now (`up = true`) or only once the environment is brought up.
4. Wait for the plan. Expect **2 to add and nothing to change or destroy**, or only a validation if the environment is down. Report anything else as a problem.

Finish with the PR link and what merging will do. Leave merging to the person.
