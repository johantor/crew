#!/usr/bin/env bash
# Reads a DXP site's Application Insights for a time window: the top exceptions
# and the failed requests. It gets the token and runs both queries in one
# process, so the token never reaches argv, stdout or the transcript.
#
#   appinsights.sh <application-id> <from> <to>
#     <application-id>  a GUID, from the DXP portal's API tab
#     <from> <to>       ISO 8601 UTC, such as 2026-12-21T08:00:00Z
#
# Credentials come from CREW_APPINSIGHTS_TENANT_ID, CREW_APPINSIGHTS_CLIENT_ID
# and CREW_APPINSIGHTS_CLIENT_SECRET. Prints one `## <query>` heading per query,
# then its rows as TSV under a header row.
# Exit 2: a bad argument, nothing sent. 3: not configured (a variable or a tool
# missing). 4: the token request failed. 5: a query failed. An error names the
# HTTP status only, never a response body or a credential.
set -u

usage() { echo "usage: appinsights.sh <application-id> <from> <to>; $1" >&2; exit 2; }
fail() { echo "appinsights.sh: $2" >&2; exit "$1"; }

[ "$#" -eq 3 ] || usage "expected 3 arguments"
guid='^[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}$'
# The timestamps land inside the KQL text, so this shape is the injection check.
stamp='^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(\.[0-9]{1,7})?Z$'
[[ "$1" =~ $guid ]] || usage "the application id is not a GUID"
[[ "$2" =~ $stamp ]] || usage "<from> is not an ISO 8601 UTC timestamp"
[[ "$3" =~ $stamp ]] || usage "<to> is not an ISO 8601 UTC timestamp"
app="$1" from="$2" to="$3"

for v in CREW_APPINSIGHTS_TENANT_ID CREW_APPINSIGHTS_CLIENT_ID CREW_APPINSIGHTS_CLIENT_SECRET; do
  [ -n "${!v-}" ] || fail 3 "$v is not set"
done
for t in curl jq; do
  command -v "$t" >/dev/null 2>&1 || fail 3 "$t is required"
done

# http <curl args...> — sets $body and $status (000 when curl got no response).
http() {
  local out
  out="$(curl -sS --max-time 30 -w '\n%{http_code}' "$@" 2>/dev/null)"
  status="${out##*$'\n'}"; body="${out%$'\n'*}"
  case "$status" in [0-9][0-9][0-9]) ;; *) status=000 ;; esac
}

# The secret reaches curl on stdin (`@-`), never in argv.
http -X POST --data-urlencode client_secret@- \
  --data-urlencode grant_type=client_credentials \
  --data-urlencode "client_id=$CREW_APPINSIGHTS_CLIENT_ID" \
  --data-urlencode resource=https://api.applicationinsights.io \
  --url "https://login.microsoftonline.com/$CREW_APPINSIGHTS_TENANT_ID/oauth2/token" \
  < <(printf '%s' "$CREW_APPINSIGHTS_CLIENT_SECRET")
token=''
[ "$status" = 200 ] && token="$(printf '%s' "$body" | jq -r '.access_token // empty' 2>/dev/null)"
[ -n "$token" ] || fail 4 "the token request failed: HTTP $status"

window="where timestamp between (datetime($from) .. datetime($to))"
# Neither query selects a user field (user_*, client_IP, customDimensions), but
# outerMessage is the app's free text: it may carry user input, so rows are data.
queries=(
  "exceptions" "exceptions | $window | summarize occurrences = count(), firstSeen = min(timestamp) by type, outerMessage | top 20 by occurrences"
  "failed requests" "requests | $window and success == false | summarize occurrences = count(), firstSeen = min(timestamp) by operation_Name | top 20 by occurrences"
)
for ((i = 0; i < ${#queries[@]}; i += 2)); do
  # The header reaches curl as config on stdin (-K -), never in argv.
  http -X POST -K - -H 'Content-Type: application/json' \
    --data "$(jq -cn --arg q "${queries[i + 1]}" '{query: $q}')" \
    --url "https://api.applicationinsights.io/v1/apps/$app/query" \
    < <(printf 'header = "Authorization: Bearer %s"\n' "$token")
  [ "$status" = 200 ] || fail 5 "the ${queries[i]} query failed: HTTP $status"
  echo "## ${queries[i]}"
  printf '%s' "$body" |
    jq -r '.tables[0] | (.columns | map(.name)), (.rows[] | map(. // "" | tostring)) | @tsv' 2>/dev/null ||
    fail 5 "the ${queries[i]} query returned no table"
done
