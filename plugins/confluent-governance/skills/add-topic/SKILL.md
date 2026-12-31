---
name: add-topic
description: Add a Kafka topic and its Avro schema for one domain, in a live repo that uses confluent-governance-demo-modules, and open a pull request for it. Use when someone asks to add, create, or set up a topic, event stream, or topic schema for a domain such as orders or customers.
---

# Add a topic

Add one topic to a domain's list, with its schema, and open a PR. The PR's plan and a person's review decide what happens next.

**Never** apply, destroy, or merge. Never read SSM parameters or Terraform state, which hold keys. Never change more than one team's files in a PR. `schemas/<domain>/` belongs to that domain's team.

## 1. Check the repo

- `domains/root.hcl` must exist. If not, this repo does not use the expected layout: say so and stop.
- `governance/<environment>/<domain>-access/` must exist. If not, governance has to onboard the domain first, in its own PR: say so and stop.
- Units must use the `topics` module. If they use `topic`, the repo needs to upgrade first: say so and stop.
- If the topic is already in a unit for that environment, this is a change, not a new topic: say so and stop.

## 2. Find out what is needed

Ask for whatever the request leaves out, all at once:

- **domain** and **topic name**. The full name is `<domain>.<topic>`. The dot marks the owner and Confluent enforces it; underscores only separate words, as in `orders.order_placed`.
- **events or state**. Events (`order_placed`) keep every message for a while. State (`customer`) keeps the latest message for each key.
- **the message key**, such as `order_id`
- **fields and types**. Do not invent fields. If you suggest some, label them as suggestions and get a yes.
- **environment**. Use `development` unless told otherwise. If the topic is not in development yet, recommend starting there.

If a field looks like personal data, such as an email address, point it out before going on.

## 3. Find the module version

Keep the version already in the domain's unit. If it has no unit yet, copy the `source` line from any unit in that environment and change only the module name to `topics`. Do not pick a newer version: upgrades are separate PRs.

Then read the `topics` module's README **at that version**, for its inputs and limits:
`https://raw.githubusercontent.com/<owner>/<modules repo>/<ref>/topics/README.md`

If it disagrees with this skill, follow the README.

## 4. Write the schema

Create `schemas/<domain>/<topic>/value-1.0.0.avsc`:

- a record named in PascalCase, with `"namespace": "<domain>.v1"` and `"version": "1.0.0"`
- a `doc` that says what one message means and names its key. Keys are plain strings.
- snake_case fields, and `timestamp-millis` for times

If the topic is already in another environment, use the schema file it has there. **Never edit, rename, or delete a published schema file:** consumers pin them.

## 5. Add the topic

Add an entry to `topics` in `domains/<domain>/<environment>/terragrunt.hcl`. If the domain has no such file, create it:

```hcl
include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "git::https://github.com/lmeadors/confluent-governance-demo-modules.git//topics?ref=<version>"
}

inputs = {
  topics = {
    # Events, kept for 7 days.
    order_placed = {
      schema        = file("${get_repo_root()}/schemas/orders/order_placed/value-1.0.0.avsc")
      partitions    = 1
      config        = { "retention.ms" = "604800000" }
      compatibility = "FULL_TRANSITIVE"
    }
  }
}
```

- The name leaves out the domain, which `root.hcl` supplies.
- For state, use `config = { "cleanup.policy" = "compact" }`.
- Use 1 partition unless asked for more. Partitions can cost money, cannot be reduced later, and adding them changes which partition a key goes to.
- Recommend `FULL_TRANSITIVE`, so that consumers can stay on an older schema. It allows adding or removing only fields that have defaults. If the user does not want it, leave `compatibility` out.

## 6. Keep it up to date

If `.github/dependabot.yml` does not cover `/domains/<domain>/<environment>`, add an entry like the ones for other domains. Give each domain its own entry, so no PR crosses teams.

## 7. Check, then open the PR

1. Run `terragrunt hcl fmt` on the unit, and check that the schema file is valid JSON.
2. Branch from an up-to-date default branch, and commit only these files.
3. Open the PR. Give the full topic name, whether it holds events or state, its key, and its partitions. Read `governance/<environment>/status.hcl` and say plainly whether merging creates the topic now (`up = true`) or only once the environment is brought up.
4. Wait for the plan. Expect **2 to add, or 3 with `compatibility`, and nothing to change or destroy**, or only a validation if the environment is down. Report anything else as a problem.

Finish with the PR link and what merging will do. Leave merging to the person.
