#!/usr/bin/env bash
# Hands a crew plan to a factory site (github.com/johantor/factory), for /crew:send.
#
#   factory.sh repo <git remote address> [<name>]
#     prints, tab-separated, the factory's name for that repository, the branch it builds
#     from, and its tracker (github or azure); `-` where the settings are not readable here
#   factory.sh send <repo> <plan file> <task file> [<work item number>]
#     queues the plan and prints the item's id
#
# The site and its access key come from CREW_FACTORY_URL and CREW_FACTORY_KEY. The key
# reaches curl on stdin, never argv or stdout.
# Exit 2: a bad argument, nothing sent. 3: not configured. 4: the site did not answer, or
# refused the key. 5: no single repository matches. 6: the site refused the plan.
set -u

usage() { echo "usage: factory.sh repo <address> [<name>] | send <repo> <plan> <task> [<work item>]; $1" >&2; exit 2; }
fail() { echo "factory.sh: $2" >&2; exit "$1"; }

# http <curl args...> — sets $body and $status (000 when curl got no response).
# The factory is on this computer or this network, so the key goes through no proxy.
http() {
  local out
  out="$(curl -sS --max-time 30 --noproxy '*' -K - -H "Origin: $origin" -w '\n%{http_code}' "$@" 2>/dev/null \
    < <(printf 'header = "Cookie: factory-key=%s"\n' "$CREW_FACTORY_KEY"))"
  status="${out##*$'\n'}"; body="${out%$'\n'*}"
  case "$status" in [0-9][0-9][0-9]) ;; *) status=000 ;; esac
  case "$status" in
    000) fail 4 "no answer from $site: is the factory running?" ;;
    401) fail 4 "$site refused CREW_FACTORY_KEY" ;;
  esac
}

# address <git address> — one spelling for the https and ssh forms of a repository.
address() {
  local a
  a="$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')"
  a="${a#*://}"; a="${a#*@}"; a="${a%/}"; a="${a%.git}"
  case "$a" in
    ssh.dev.azure.com:v3/*/*/*)
      a="${a#*:v3/}"
      a="dev.azure.com/${a%/*}/_git/${a##*/}" ;;
    *) a="${a/://}" ;;
  esac
  printf '%s' "$a"
}

# setting <factory.yml> <key> — a top-level value, without quotes or a comment.
setting() {
  sed -n "s/^$2:[[:space:]]*[\"']\{0,1\}\([^\"'[:space:]]*\).*/\1/p" "$1" | head -n 1
}

case "${1-}" in
  repo) { [ "$#" -eq 2 ] || [ "$#" -eq 3 ]; } && [ -n "$2" ] || usage "expected an address" ;;
  send)
    [ "$#" -eq 4 ] || [ "$#" -eq 5 ] || usage "expected a repo, a plan and a task"
    [ -s "$3" ] || usage "no plan at $3"
    [ -s "$4" ] || usage "no task text at $4"
    [[ "${5-}" =~ ^[0-9]*$ ]] || usage "a work item is a number" ;;
  *) usage "unknown command" ;;
esac

for v in CREW_FACTORY_URL CREW_FACTORY_KEY; do
  [ -n "${!v-}" ] || fail 3 "$v is not set"
done
for t in curl jq; do
  command -v "$t" >/dev/null 2>&1 || fail 3 "$t is required"
done
site="${CREW_FACTORY_URL%/}"
[[ "$site" =~ ^https?://[A-Za-z0-9.-]+(:[0-9]+)?$ ]] ||
  fail 3 "CREW_FACTORY_URL is not an address like http://localhost:4700"
# The key lands inside curl's config syntax, so this shape is the injection check.
[[ "$CREW_FACTORY_KEY" =~ ^[A-Za-z0-9._~-]+$ ]] || fail 3 "CREW_FACTORY_KEY is not an access key"
# The site takes a change only from its own pages, and compares with http whatever the scheme.
# curl leaves a default port out of Host, so it has to go here too.
case "$site" in
  http://*:80) site="${site%:80}" ;;
  https://*:443) site="${site%:443}" ;;
esac
origin="http://${site#*://}"

if [ "$1" = repo ]; then
  http --url "$site/api/state"
  names="$(printf '%s' "$body" | jq -r '.repos[]' 2>/dev/null)" || names=''
  [ "$status" = 200 ] && [ -n "$names" ] || fail 4 "$site lists no repositories: HTTP $status"
  # The site gives names only. The settings are in the factory's own folder, when it is here.
  settings=''
  case "$site" in
    *://localhost|*://localhost:*|*://127.0.0.1|*://127.0.0.1:*)
      settings="${FACTORY_HOME:-$HOME/.factory}/repos" ;;
  esac
  wanted="$(address "$2")" matches=()
  while IFS= read -r name; do
    if [ -n "${3-}" ]; then
      if [ "$name" = "$3" ]; then matches+=("$name"); fi
    elif [ -n "$settings" ] && [ -r "$settings/$name/factory.yml" ] &&
      [ "$(address "$(setting "$settings/$name/factory.yml" repo)")" = "$wanted" ]; then
      matches+=("$name")
    fi
  done <<<"$names"
  if [ "${#matches[@]}" -ne 1 ]; then
    fail 5 "${#matches[@]} of the factory's repositories match this one; it has: ${names//$'\n'/, }"
  fi
  file="$settings/${matches[0]}/factory.yml" base='' tracker=''
  if [ -n "$settings" ] && [ -r "$file" ]; then
    base="$(setting "$file" baseBranch)"
    if [ "$(setting "$file" githubIssues)" = true ]; then
      tracker=github
    elif grep -q '^azureBoards:' "$file"; then
      tracker=azure
    fi
  fi
  printf '%s\t%s\t%s\n' "${matches[0]}" "${base:--}" "${tracker:--}"
  exit 0
fi

# Without an earlier send's mark: `lead` in the factory would stop on it.
request="$(mktemp)" || fail 3 "cannot write a temporary file"
trap 'rm -f "$request"' EXIT
jq -n --arg repo "$2" --rawfile plan "$3" --rawfile brief "$4" --arg workItem "${5-}" \
  '{$repo, plan: ($plan | gsub("(?<a>^|\\n)sent:[^\\n]*"; .a)), $brief} + (if $workItem == "" then {} else {$workItem} end)' >"$request" ||
  fail 2 "cannot read the plan or the task"
http -X POST -H 'Content-Type: application/json' --data-binary "@$request" --url "$site/api/items"
if [ "$status" != 200 ]; then
  reason="$(printf '%s' "$body" | jq -r '.error // empty' 2>/dev/null | head -n 1 | cut -c1-300)"
  fail 6 "the factory refused the plan: ${reason:-HTTP $status}"
fi
id="$(printf '%s' "$body" | jq -r '.id // empty' 2>/dev/null)"
[ -n "$id" ] || fail 4 "$site answered without an item id; look at the site before you send again"
echo "$id"
