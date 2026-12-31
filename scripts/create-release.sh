#!/usr/bin/env bash
# Creates the GitHub Release, and its tag, for the version in the checked-out commit.
# auto-release.yml runs it on each push to main; a version that has a tag, or no
# CHANGELOG entry, is skipped. Needs GH_TOKEN, GITHUB_REPOSITORY and GITHUB_SHA.
#
# Runs can start late and finish in any order. By default gh tags main's head and may mark an
# older version Latest, so both are set explicitly.
set -euo pipefail

manifest="plugin/.claude-plugin/plugin.json"
version="$(jq -er '.version' "$manifest")"
tag="v${version}"
if git rev-parse --verify --quiet "refs/tags/${tag}" >/dev/null; then
  echo "Tag $tag already exists – skipping."
  exit 0
fi
if ! grep -qF "## [${version}]" CHANGELOG.md; then
  echo "::warning::No CHANGELOG entry for $tag – skipping."
  exit 0
fi

git fetch --quiet origin main
newest="$(git show "FETCH_HEAD:$manifest" | jq -er '.version')"
latest=false
if [ "$version" = "$newest" ]; then latest=true; fi

notes="$("$(dirname "$0")/release-notes.sh" . "$version")"
gh release create "$tag" --repo "$GITHUB_REPOSITORY" --target "$GITHUB_SHA" \
  --latest="$latest" --title "crew v${version}" --notes "$notes"
