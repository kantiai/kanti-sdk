#!/bin/sh
set -eu
DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
REPO_ROOT="$(CDPATH= cd -- "$DIR/../.." && pwd)"

plutil -lint "$REPO_ROOT/alfred/info.plist" >/dev/null
[ -f "$REPO_ROOT/alfred/dist/kanti-tts.alfredworkflow" ]

OUT="${TMPDIR:-/tmp}/alfred_got.txt"
"$REPO_ROOT/core/native/build/kanti-tts" --lines "$REPO_ROOT/test/sentences.txt" > "$OUT"
cmp "$OUT" "$REPO_ROOT/test/expected.txt"
echo "PASS alfred: 50 of 50 sentences match, sample for sample"
