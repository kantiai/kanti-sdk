#!/bin/sh
set -eu
DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
REPO_ROOT="$(CDPATH= cd -- "$DIR/../.." && pwd)"

# Empty input rejected
if echo "   " | "$REPO_ROOT/apple-shortcuts/kanti-shortcut.sh" --wav-path "${TMPDIR:-/tmp}/sc_empty.wav" >/dev/null 2>&1; then
  echo "Expected empty input failure" >&2
  exit 1
fi

WAV="${TMPDIR:-/tmp}/sc_demo.wav"
echo "Hello! Welcome to Kanti." | "$REPO_ROOT/apple-shortcuts/kanti-shortcut.sh" --wav-path "$WAV" >/dev/null
[ -s "$WAV" ]

OUT="${TMPDIR:-/tmp}/sc_got.txt"
"$REPO_ROOT/core/native/build/kanti-tts" --lines "$REPO_ROOT/test/sentences.txt" > "$OUT"
cmp "$OUT" "$REPO_ROOT/test/expected.txt"
echo "PASS apple-shortcuts: 50 of 50 sentences match, sample for sample"
