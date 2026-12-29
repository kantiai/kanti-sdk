#!/bin/sh
set -eu
# Apple Shortcuts / macOS Quick Action script for Kanti Tiny.
# Reads Shortcut Input from stdin (or $1), speaks aloud via afplay, or outputs a 24 kHz WAV path with --wav-path.

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
CLI="${KANTI_BIN:-$SCRIPT_DIR/../core/native/build/kanti-tts}"
OUT_PATH=""

if [ "${1:-}" = "--wav-path" ] && [ -n "${2:-}" ]; then
  OUT_PATH="$2"
  shift 2
fi

if [ $# -gt 0 ]; then
  TEXT="$*"
else
  TEXT="$(cat)"
fi

TRIMMED="$(printf "%s" "$TEXT" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"
if [ -z "$TRIMMED" ]; then
  echo "KantiEmptyTextError: Shortcut input text must not be empty." >&2
  exit 3
fi

if [ -n "$OUT_PATH" ]; then
  printf "%s" "$TRIMMED" | "$CLI" --stdin -o "$OUT_PATH"
  printf "%s\n" "$OUT_PATH"
  exit 0
fi

WAV="${TMPDIR:-/tmp}/kanti-shortcut-$$.wav"
trap 'rm -f "$WAV"' EXIT INT TERM
printf "%s" "$TRIMMED" | "$CLI" --stdin -o "$WAV"
afplay "$WAV"
