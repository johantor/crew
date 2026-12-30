#!/usr/bin/env bash
# Behavioral tests for hooks/read-guard.sh (context-hygiene guard; fails OPEN).
# shellcheck source=tests/lib.sh
# shellcheck disable=SC1090,SC1091
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
HOOK="read-guard.sh"

work="$(new_tmpdir)"

big="$work/big.txt"
small="$work/small.txt"
# The guard only inspects byte size, so the content is irrelevant — printf a run
# of spaces of a known length (portable; avoids /dev/zero + NUL-translating tr).
printf '%*s' 70000 '' > "$big"      # > 64 KiB
printf '%*s' 1000  '' > "$small"    # <= 64 KiB

assert_block "raw read of a >64 KiB file" "$HOOK" "$(payload_read "$big")" "Don't read it raw"
assert_allow "raw read of a small file"   "$HOOK" "$(payload_read "$small")"

# A bounded read (explicit limit <= 2000 lines) is exactly what the guard wants,
# so it passes regardless of size; a limit above the cap falls through to the
# size check and is blocked.
assert_allow "big file with a bounded limit (<= 2000)" "$HOOK" "$(payload_read "$big" 500)"
assert_block "big file with an over-cap limit"         "$HOOK" "$(payload_read "$big" 5000)" "Don't read it raw"

# Images and PDFs pass at any size. SVG is text, and only the file's own extension counts.
mkdir "$work/shots.png"
for name in shot.png shot.jpg shot.jpeg shot.gif shot.webp SHOT.PNG doc.pdf DOC.PDF; do
  cp "$big" "$work/$name"
  assert_allow "big image or PDF: $name" "$HOOK" "$(payload_read "$work/$name")"
done
for name in icon.svg shot.png.txt doc.pdf.txt shots.png/log.txt; do
  cp "$big" "$work/$name"
  assert_block "big file that is no image or PDF: $name" "$HOOK" "$(payload_read "$work/$name")" "Don't read it raw"
done

# Fail open on missing inputs.
assert_allow "nonexistent path"        "$HOOK" "$(payload_read "$work/does-not-exist.txt")"
assert_allow "missing file_path field" "$HOOK" '{"tool_input": {}}'

finish
