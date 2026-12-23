#!/usr/bin/env bash
# Confirms that a tag is a proper gitty release. Run it before pushing the tag,
# because pushed tags cannot be moved or deleted.
#
# Usage: .github/scripts/check-release.sh 0.1.0
set -euo pipefail

tag="${1:?usage: check-release.sh <tag>}"
fail() { echo "error: $*" >&2; exit 1; }

[[ "$tag" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]] \
  || fail "'$tag' is not X.Y.Z (no 'v' prefix, no suffix)"
branch="${BASH_REMATCH[1]}.${BASH_REMATCH[2]}/releases"

commit=$(git rev-parse --verify --quiet "refs/tags/$tag^{commit}") || fail "tag $tag does not exist"

version=$(git show "$commit:VERSION") || fail "$tag has no VERSION file"
[[ "$version" == "$tag" ]] || fail "VERSION at $tag says '$version'"

# The local branch if there is one (before a push), otherwise origin's (in CI).
ref=$(git rev-parse --verify --quiet "refs/heads/$branch") \
  || ref=$(git rev-parse --verify --quiet "refs/remotes/origin/$branch") \
  || fail "branch $branch does not exist"
git merge-base --is-ancestor "$commit" "$ref" || fail "$tag is not on $branch"

echo "ok: $tag matches VERSION and is on $branch"
