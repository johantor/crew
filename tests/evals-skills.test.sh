#!/usr/bin/env bash
# Behavior tests for evals/skills.sh, with `claude` stubbed: the plugin and the cases reach a
# copy, each fixture lands beside its script, options pass through, and the checkout is untouched.
# shellcheck source=tests/lib.sh
# shellcheck disable=SC1090,SC1091
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

check() {  # <name> <expected> <actual>
  if [ "$2" = "$3" ]; then _pass; else _fail "$1: expected [$2], got [$3]"; fi
}
has() { if [ -e "$1" ]; then echo yes; else echo no; fi; }

stubs="$(new_tmpdir)"
cat >"$stubs/claude" <<'EOF'
#!/bin/sh
printf '%s\n' "$@" >"$CLAUDE_STUB_ARGS"
exit 7
EOF
chmod +x "$stubs/claude"
export PATH="$stubs:$PATH" CLAUDE_STUB_ARGS="$FIXTURE_ROOT/claude-args"

out="$(new_tmpdir)"
status=0
CREW_EVAL_OUT="$out" bash "$ROOT/evals/skills.sh" --case 'why *' --runs 1 || status=$?
copy="$(sed -n 3p "$CLAUDE_STUB_ARGS")"

check "the eval's exit code is passed on" "7" "$status"
check "the target is a copy under CREW_EVAL_OUT" "$out" "${copy%/skills-*/plugin}"
check "the copy holds the plugin" "yes" "$(has "$copy/.claude-plugin/plugin.json")"
check "options come last, so they override the defaults" "--case|why *|--runs|1|" \
  "$(tail -4 "$CLAUDE_STUB_ARGS" | tr '\n' '|')"
for script in "$ROOT"/evals/skills/*/fixture.sh; do
  case_name="$(basename "$(dirname "$script")")"
  work="$(new_tmpdir)"
  (cd "$work" && bash "$copy/evals/$case_name/fixture.sh")
  check "$case_name: the fixture fills the workspace" "yes" "$(has "$work/src/queue.js")"
done
check "nothing lands in the shipped plugin" "no" "$(has "$ROOT/plugin/evals")"

variant="$(new_tmpdir)"
mkdir "$variant/plugin"
touch "$variant/plugin/marker"
CREW_EVAL_OUT="$out" CREW_EVAL_PLUGIN="$variant/plugin" bash "$ROOT/evals/skills.sh" || true
check "CREW_EVAL_PLUGIN names the plugin under test" "yes" \
  "$(has "$(sed -n 3p "$CLAUDE_STUB_ARGS")/marker")"

finish
