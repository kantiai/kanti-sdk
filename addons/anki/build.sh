#!/bin/sh
set -eu
DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
REPO_ROOT="$(CDPATH= cd -- "$DIR/.." && pwd)"
CROSS="$REPO_ROOT/core/native/build/cross"

rm -rf "$DIR/addon/native"
mkdir -p "$DIR/addon/native" "$DIR/dist"
cp "$REPO_ROOT/LICENSE" "$REPO_ROOT/NOTICE" "$REPO_ROOT/CMUDICT-LICENSE" "$DIR/addon/"

if [ -d "$CROSS" ]; then
  for plat in darwin-arm64 darwin-x86_64 linux-x86_64 linux-aarch64 windows-x86_64; do
    if [ -d "$CROSS/$plat" ]; then
      mkdir -p "$DIR/addon/native/$plat"
      for f in libkanti.dylib libkanti.so kanti.dll; do
        [ -f "$CROSS/$plat/$f" ] && cp "$CROSS/$plat/$f" "$DIR/addon/native/$plat/"
      done
    fi
  done
else
  if [ "$(uname -s)" = "Darwin" ]; then
    cp "$REPO_ROOT/core/native/build/libkanti.dylib" "$DIR/addon/native/"
  else
    cp "$REPO_ROOT/core/native/build/libkanti.so" "$DIR/addon/native/"
  fi
fi

# Per AnkiWeb rules: zip root must contain __init__.py directly (no top-level folder, no __pycache__)
rm -rf "$DIR/addon/__pycache__"
rm -f "$DIR/dist/kanti-tts.ankiaddon"
(cd "$DIR/addon" && zip -rq "$DIR/dist/kanti-tts.ankiaddon" . -x "*/__pycache__/*" "*.pyc")
ls -lh "$DIR/dist/kanti-tts.ankiaddon"
