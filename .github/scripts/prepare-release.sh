#!/usr/bin/env bash
# Makes a release locally with gitty and checks it. It pushes nothing.
#
# Run it from main for a new version, or from x.y/main to patch an older one.
set -euo pipefail

fail() { echo "error: $*" >&2; exit 1; }
cd "$(git rev-parse --show-toplevel)"

branch=$(git branch --show-current)
[[ "$branch" =~ ^([0-9]+\.[0-9]+/)?main$ ]] || fail "switch to main or x.y/main first, not '$branch'"
[[ -z "$(git status --porcelain)" ]] || fail "there are uncommitted changes"
git fetch --quiet --tags origin
[[ "$(git rev-parse HEAD)" == "$(git rev-parse "origin/$branch")" ]] || fail "$branch does not match origin/$branch"

tag=$(sed 's/-dev$//' VERSION)
line=${tag%.*}
gitty r
.github/scripts/check-release.sh "$tag"

refs="$line/main $line/releases $tag"
[[ "$branch" == main ]] && refs="main $refs"
echo
echo "Nothing is public yet. To publish $tag:"
echo "  git push --atomic origin $refs"
