#!/usr/bin/env bash
# Behavior tests for scripts/appinsights.sh: a bad argument never reaches curl,
# each failure has its own exit code and prints no body or credential, and the
# token and secret travel on curl's stdin, never in argv or on stdout.
# shellcheck source=tests/lib.sh
# shellcheck disable=SC1090,SC1091
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
AI="$(cd "$(dirname "${BASH_SOURCE[0]}")/../plugin/scripts" && pwd)/appinsights.sh"

check() {  # <name> <expected> <actual>
  if [ "$2" = "$3" ]; then _pass; else _fail "$1: expected [$2], got [$3]"; fi
}
has() { case "$2" in *"$1"*) echo yes ;; *) echo no ;; esac; }

# No network: the fake curl logs its argv and stdin, then answers the token or
# the query endpoint with the body and status the case sets.
fakebin="$(new_tmpdir)"
# shellcheck disable=SC2016  # the fake script's own expansions
printf '%s\n' '#!/bin/sh' \
  'printf "%s\n" "$*" >>"$FAKE_LOG/argv"; cat >>"$FAKE_LOG/stdin"' \
  'case "$*" in' \
  '  *login.microsoftonline.com*) printf "%s\n%s" "$AUTH_BODY" "$AUTH_STATUS" ;;' \
  '  *) printf "%s\n%s" "$QUERY_BODY" "$QUERY_STATUS" ;;' \
  'esac' >"$fakebin/curl"
chmod +x "$fakebin/curl"

app=0f8fad5b-d9cb-469f-a165-70867728950e
from=2026-12-21T07:00:00Z to=2026-12-21T09:00:00.5Z
secret='s3cr&t=x' token=tok-ZZTOKENZZ
rows='{"tables":[{"columns":[{"name":"type"},{"name":"occurrences"}],"rows":[["System.Exception",3],["Other",null]]}]}'

# ai <args...> — runs the script on the fake curl with a fresh log; sets
# $out, $err, $rc and $log.
ai() {
  log="$(new_tmpdir)"
  out="$(FAKE_LOG="$log" PATH="$fakebin:$PATH" \
    CREW_APPINSIGHTS_TENANT_ID="${TENANT-tenant-1}" CREW_APPINSIGHTS_CLIENT_ID=client-1 \
    CREW_APPINSIGHTS_CLIENT_SECRET="${SECRET-$secret}" \
    AUTH_BODY="${AUTH_BODY-"{\"access_token\":\"$token\"}"}" AUTH_STATUS="${AUTH_STATUS-200}" \
    QUERY_BODY="${QUERY_BODY-$rows}" QUERY_STATUS="${QUERY_STATUS-200}" \
    bash "$AI" "$@" 2>"$log/err")"
  rc=$?; err="$(cat "$log/err")"
}

# --- bad arguments: exit 2, curl never runs --------------------------------------
for bad in "not-a-guid $from $to" "$app 2026-12-21 $to" "$app $from 2026-12-21T09:00:00+01:00" \
  "$app $from 2026-12-21T09:00:00Z)|take" "$app $from"; do
  # shellcheck disable=SC2086  # split on purpose: each case is an argument list
  ai $bad
  check "bad arguments exit 2: $bad" "2" "$rc"
  check "bad arguments never reach curl: $bad" "no" "$([ -e "$log/argv" ] && echo yes || echo no)"
done

# --- not configured: exit 3, naming the variable, never a value ------------------
SECRET='' ai "$app" "$from" "$to"
check "a missing secret exits 3" "3" "$rc"
check "the error names the variable" "yes" "$(has CREW_APPINSIGHTS_CLIENT_SECRET "$err")"
check "a missing variable never reaches curl" "no" "$([ -e "$log/argv" ] && echo yes || echo no)"
TENANT='' ai "$app" "$from" "$to"
check "a missing tenant exits 3" "3" "$rc"
check "the error names the tenant variable" "yes" "$(has CREW_APPINSIGHTS_TENANT_ID "$err")"

# --- the token request fails: exit 4, the status only ---------------------------
AUTH_BODY='{"error":"BODY-MARKER"}' AUTH_STATUS=401 ai "$app" "$from" "$to"
check "a refused token request exits 4" "4" "$rc"
check "the auth error names the status" "yes" "$(has 'HTTP 401' "$err")"
check "the auth error prints no body" "no" "$(has BODY-MARKER "$err$out")"
AUTH_BODY='{}' ai "$app" "$from" "$to"
check "a 200 with no token exits 4" "4" "$rc"

# --- a query fails: exit 5, the status only -------------------------------------
QUERY_BODY='{"error":"BODY-MARKER"}' QUERY_STATUS=400 ai "$app" "$from" "$to"
check "a failed query exits 5" "5" "$rc"
check "the query error names the status" "yes" "$(has 'HTTP 400' "$err")"
check "the query error prints no body" "no" "$(has BODY-MARKER "$err$out")"
QUERY_BODY='not json' ai "$app" "$from" "$to"
check "a query answer with no table exits 5" "5" "$rc"

# --- success: rows under one heading per query, no credential anywhere visible ---
ai "$app" "$from" "$to"
check "a good run exits 0" "0" "$rc"
check "both queries print a heading" "## exceptions|## failed requests" "$(grep '^## ' <<<"$out" | paste -sd'|' -)"
check "rows print as TSV, null as empty" "type	occurrences|System.Exception	3|Other	" \
  "$(sed -n '2,4p' <<<"$out" | paste -sd'|' -)"
check "the window bounds the query" "yes" "$(has "datetime($from) .. datetime($to)" "$(cat "$log/argv")")"
check "stdout and stderr carry no token" "no" "$(has "$token" "$out$err")"
check "argv carries no token" "no" "$(has "$token" "$(cat "$log/argv")")"
check "argv carries no secret" "no" "$(has "$secret" "$(cat "$log/argv")")"
check "the secret reaches curl on stdin" "yes" "$(has "$secret" "$(cat "$log/stdin")")"
check "the token reaches curl as a header on stdin" "yes" \
  "$(has "Authorization: Bearer $token" "$(cat "$log/stdin")")"

finish
