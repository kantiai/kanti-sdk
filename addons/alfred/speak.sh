#!/bin/sh
set -eu
DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
CLI="$DIR/kanti-tts"
if [ ! -x "$CLI" ]; then
  CLI="$DIR/../core/native/build/kanti-tts"
fi
TEXT="$(printf "%s" "${1:-}" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"
if [ -z "$TEXT" ]; then
  echo "KantiEmptyTextError: text to speak must not be empty." >&2
  exit 3
fi
WAV="${TMPDIR:-/tmp}/kanti-alfred-$$.wav"
trap 'rm -f "$WAV"' EXIT INT TERM
printf "%s" "$TEXT" | "$CLI" --stdin -o "$WAV"
afplay "$WAV"
