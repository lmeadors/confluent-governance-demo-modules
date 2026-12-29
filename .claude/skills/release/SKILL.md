---
name: release
description: Release a new version of these modules, or a patch to an older one. Use when asked to release, publish, tag, or cut a version, or to patch one such as 0.1. Not for merging a PR.
argument-hint: "[x.y to patch an older version]"
---

# Release the modules

Pushing the tag is permanent: tags cannot be moved or deleted, and environments trust them. **Always ask before pushing**, even if the request already said to release.

With no argument, release the next version from `main`. With an argument such as `0.1`, patch that version from `0.1/main`.

## 1. Look at what would be released

Switch to the branch, pull it, and find the last version on it: `git describe --tags --abbrev=0`.

- List the PRs and commits since then, and the files changed. If nothing but `VERSION` changed, say so and stop.
- Check that the last commit's PR passed its checks. If not, stop.
- Say what an upgrade will do to consumers: which modules changed, and whether live resources would be updated, replaced, or destroyed. If anything would be replaced or destroyed, or an input was removed or renamed, make that the first thing you say.

The version comes from `VERSION`. Do not choose another one.

## 2. Prepare it

This makes the release locally and checks it. It pushes nothing.

```shell
bash <(git show origin/main:.github/scripts/prepare-release.sh)
```

It is read from `main` because older branches do not have it. If it fails, stop and show the error. Do not work around it.

## 3. Ask

Show the version, what is in it, what an upgrade will do, and the push command the script printed. Then ask whether to publish.

If the answer is no, undo it. This is only safe before the push:

```shell
git switch <branch>
git reset --hard origin/<branch>
git tag -d <version>
```

Then delete the `x.y/main` and `x.y/releases` branches if this release created them. For a patch, reset them to match `origin` instead.

## 4. Publish

Run the push command exactly as printed. Then:

1. Wait for the `release-check` workflow on the tag. If it fails, do not try to fix the tag. Tell the user not to use that version, and to release the next one.
2. Check that the GitHub release exists: `gh release view <version>`. Versions patched from `0.1` or `0.2` need it made by hand, because their workflow is older: `gh release create <version> --verify-tag --title <version> --generate-notes --latest=false`.
3. Read the notes. They list merged PRs, and Dependabot shows them to consumers. Add a short summary at the top with what an upgrade changes, using `gh release edit <version> --notes-file`.

## 5. Report

Give the release link, what an upgrade changes, and what comes next:

- **A new version:** upgrade development first, then production. Dependabot waits 3 days before proposing it.
- **A patch:** Dependabot may propose the newest version instead, so upgrades to a patch may need a PR by hand. If `main` has the same problem, the fix must also go there, through a PR.
