#!/usr/bin/env bash
# Runs the skill evals (evals/README.md, Skill evals) with `claude plugin eval`, which only finds
# cases inside the plugin. They are copied into a throwaway copy, so they never ship to users.
# Any argument is passed on: `evals/skills.sh --case 'why-*' --runs 1`.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
out="${CREW_EVAL_OUT:-${TMPDIR:-/tmp}/crew-evals}/skills-$(date +%Y%m%d-%H%M%S)-$$"
mkdir -p "$out"
cp -R "${CREW_EVAL_PLUGIN:-$root/plugin}" "$out/plugin"
cp -R "$root/evals/skills" "$out/plugin/evals"
for script in "$out"/plugin/evals/*/fixture.sh; do
  cp -R "$root/evals/skills-fixture" "$(dirname "$script")/repo"
done

exec claude plugin eval "$out/plugin" --trust-plugin --scaffold --no-publish --max-cost-usd 5 "$@"
