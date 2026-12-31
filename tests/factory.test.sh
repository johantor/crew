#!/usr/bin/env bash
# Behavior tests for scripts/factory.sh: a bad argument or setting never reaches curl, the
# access key travels on curl's stdin and never in argv or output, a repository is matched on
# its address and never guessed, and each failure has its own exit code.
# shellcheck source=tests/lib.sh
# shellcheck disable=SC1090,SC1091
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
FACTORY="$(cd "$(dirname "${BASH_SOURCE[0]}")/../plugin/scripts" && pwd)/factory.sh"

check() {  # <name> <expected> <actual>
  if [ "$2" = "$3" ]; then _pass; else _fail "$1: expected [$2], got [$3]"; fi
}
has() { case "$2" in *"$1"*) echo yes ;; *) echo no ;; esac; }

# No network: the fake curl logs its argv, stdin and the file it was told to send.
fakebin="$(new_tmpdir)"
# shellcheck disable=SC2016  # the fake script's own expansions
printf '%s\n' '#!/bin/sh' \
  'printf "%s\n" "$*" >>"$FAKE_LOG/argv"; cat >>"$FAKE_LOG/stdin"' \
  'for a in "$@"; do case "$a" in @*) cp "${a#@}" "$FAKE_LOG/sent" ;; esac; done' \
  '[ "$FAKE_STATUS" = 000 ] && exit 7' \
  'printf "%s\n%s" "$FAKE_BODY" "$FAKE_STATUS"' >"$fakebin/curl"
chmod +x "$fakebin/curl"

key=k3y-ZZKEYZZ
work="$(new_tmpdir)"; home="$work/factory"
plan="$work/plan-date.md"; task="$work/brief-date.md"
printf 'feature: date\n- id: s1\n  status: pending\n' >"$plan"
printf 'Show the "date"\n' >"$task"
mkdir -p "$home/repos/site" "$home/repos/api" "$home/repos/gone"
printf 'repo: https://github.com/Acme/Site.git  # the site\nbaseBranch: main\ngithubIssues: true\n' >"$home/repos/site/factory.yml"
printf 'repo: "https://dev.azure.com/acme/Shop/_git/Api"\nbaseBranch: develop\nazureBoards:\n  project: Shop\n' \
  >"$home/repos/api/factory.yml"
printf 'repo: https://github.com/acme/gone\n' >"$home/repos/gone/factory.yml"

# factory <args...> — runs the script on the fake curl with a fresh log; sets $out, $err, $rc, $log.
factory() {
  log="$(new_tmpdir)"
  out="$(FAKE_LOG="$log" PATH="$fakebin:$PATH" FACTORY_HOME="$home" \
    CREW_FACTORY_URL="${URL-http://localhost:4700/}" CREW_FACTORY_KEY="${KEY-$key}" \
    FAKE_BODY="${BODY-}" FAKE_STATUS="${STATUS-200}" bash "$FACTORY" "$@" 2>"$log/err")"
  rc=$?; err="$(cat "$log/err")"
}
reached() { [ -e "$log/argv" ] && echo yes || echo no; }

# --- bad arguments: exit 2, curl never runs --------------------------------------
factory; check "no command exits 2" "2 no" "$rc $(reached)"
factory repo ''; check "an empty address exits 2" "2 no" "$rc $(reached)"
factory send site "$work/none.md" "$task"; check "a missing plan exits 2" "2 no" "$rc $(reached)"
factory send site "$plan" "$work/none.md"; check "a missing task exits 2" "2 no" "$rc $(reached)"
factory send site "$plan" "$task" 'AB#12'; check "a work item that is no number exits 2" "2 no" "$rc $(reached)"

# --- not configured: exit 3, naming the variable, never a value ------------------
KEY='' factory repo x; check "a missing key exits 3" "3 no" "$rc $(reached)"
check "the error names the variable" "yes" "$(has CREW_FACTORY_KEY "$err")"
URL='' factory repo x; check "a missing address exits 3" "3 no" "$rc $(reached)"
URL='http://localhost:4700/?key=x' factory repo x
check "an address with a key in it exits 3" "3 no" "$rc $(reached)"
KEY=$'k"\nurl = "http://evil' factory repo x
check "a key that would add curl options exits 3" "3 no" "$rc $(reached)"
check "a refused key is not printed" "no" "$(has evil "$out$err")"

# --- repo: matched on its address ------------------------------------------------
repos='{"repos":["api","site"],"items":[{"brief":"SECRET BRIEF"}]}'
for form in https://github.com/acme/site https://me@github.com/acme/site.git \
  git@github.com:acme/site.git ssh://git@github.com/acme/site; do
  BODY="$repos" factory repo "$form"
  check "$form is the factory's site" $'0 site\tmain\tgithub' "$rc $out"
done
for form in https://acme@dev.azure.com/acme/Shop/_git/Api git@ssh.dev.azure.com:v3/acme/Shop/Api; do
  BODY="$repos" factory repo "$form"
  check "$form is the factory's api" $'0 api\tdevelop\tazure' "$rc $out"
done
BODY="$repos" factory repo https://github.com/other/site
check "the same name under another owner is no match" "5" "$rc"
check "no match lists the names" "yes" "$(has 'api, site' "$err")"
check "the queue is never printed" "no" "$(has SECRET "$out$err")"
BODY="$repos" factory repo https://github.com/acme/gone
check "a repository the site does not list is no match" "5" "$rc"
BODY='{"repos":["site","twin"]}'
mkdir -p "$home/repos/twin"; cp "$home/repos/site/factory.yml" "$home/repos/twin/"
BODY="$BODY" factory repo https://github.com/acme/site
check "two matches are no match" "5" "$rc"
unset BODY
URL=http://192.168.1.20:4700 BODY="$repos" factory repo https://github.com/acme/site
check "another computer's factory is not matched on this one's files" "5" "$rc"
URL=http://localhost.example.lan:4700 BODY="$repos" factory repo https://github.com/acme/site
check "a host that only starts like localhost is another computer" "5" "$rc"
URL=http://192.168.1.20:4700 BODY="$repos" factory repo https://github.com/acme/site site
check "a given name needs no address, and leaves the rest unknown" $'0 site\t-\t-' "$rc $out"
BODY="$repos" factory repo https://github.com/other/fork api
check "a given name still brings its settings" $'0 api\tdevelop\tazure' "$rc $out"
BODY="$repos" factory repo https://github.com/acme/site nope
check "a given name the site lacks is no match" "5" "$rc"

# --- send -------------------------------------------------------------------------
BODY='{"id":"a1b2c3"}' factory send site "$plan" "$task" 42
check "send prints the id" "0 a1b2c3" "$rc $out"
check "the body holds what the site reads" \
  '{"repo":"site","plan":"feature: date\n- id: s1\n  status: pending\n","brief":"Show the \"date\"\n","workItem":"42"}' \
  "$(jq -c . "$log/sent")"
printf 'feature: date\nsent: http://localhost:4700 old1\n- id: s1\n  acceptance: mail is sent: once\n' >"$work/again.md"
BODY='{"id":"a1b2c3"}' factory send site "$work/again.md" "$task"
check "an earlier send's mark stays out, and other text stays in" \
  '"feature: date\n\n- id: s1\n  acceptance: mail is sent: once\n"' "$(jq -c .plan "$log/sent")"
BODY='{"id":"a1b2c3"}' factory send site "$plan" "$task" 42
check "the request goes to the item queue" "yes" "$(has 'http://localhost:4700/api/items' "$(cat "$log/argv")")"
check "the site sees its own origin" "yes" "$(has 'Origin: http://localhost:4700 ' "$(cat "$log/argv")")"
URL=http://localhost:80 BODY='{"id":"a1"}' factory send site "$plan" "$task"
check "a default port is not in the origin, as curl leaves it out of Host" "yes" \
  "$(has 'Origin: http://localhost ' "$(cat "$log/argv")")"
BODY='{"id":"a1b2c3"}' factory send site "$plan" "$task"
check "the key reaches curl on stdin" "yes" "$(has "factory-key=$key" "$(cat "$log/stdin")")"
check "the key never reaches argv or output" "no" "$(has "$key" "$(cat "$log/argv")$out$err")"
BODY='{"id":"a1b2c3"}' factory send site "$plan" "$task"
check "no work item, no key for it" "false" "$(jq 'has("workItem")' "$log/sent")"

# --- the site's answers ------------------------------------------------------------
STATUS=000 factory send site "$plan" "$task"
check "no answer exits 4" "4" "$rc"
STATUS=401 BODY='{"error":"Log in again"}' factory send site "$plan" "$task"
check "a refused key exits 4 and names it" "4 yes" "$rc $(has CREW_FACTORY_KEY "$err")"
STATUS=400 BODY='{"error":"Step s1 is done"}' factory send site "$plan" "$task"
check "a refused plan exits 6 with the reason" "6 yes" "$rc $(has 'Step s1 is done' "$err")"
STATUS=502 BODY='<html>' factory send site "$plan" "$task"
check "an answer with no reason names the status" "6 yes" "$rc $(has 'HTTP 502' "$err")"
BODY='{}' factory send site "$plan" "$task"
check "an answer with no id is no success" "4" "$rc"

finish
