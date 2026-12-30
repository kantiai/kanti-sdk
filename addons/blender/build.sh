#!/bin/sh
set -eu

DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
REPO_ROOT="$(CDPATH= cd -- "$DIR/.." && pwd)"
CROSS="$REPO_ROOT/core/native/build/cross"

rm -rf "$DIR/kanti_tts/native"
mkdir -p "$DIR/kanti_tts/native" "$DIR/dist"
cp "$REPO_ROOT/LICENSE" "$REPO_ROOT/NOTICE" "$REPO_ROOT/CMUDICT-LICENSE" "$DIR/kanti_tts/"

if [ -d "$CROSS" ]; then
  for plat in darwin-arm64 darwin-x86_64 linux-x86_64 linux-aarch64 windows-x86_64; do
    if [ -d "$CROSS/$plat" ]; then
      mkdir -p "$DIR/kanti_tts/native/$plat"
      for f in libkanti.dylib libkanti.so kanti.dll; do
        [ -f "$CROSS/$plat/$f" ] && cp "$CROSS/$plat/$f" "$DIR/kanti_tts/native/$plat/"
      done
    fi
  done
else
  UNAME_S="$(uname -s)"
  if [ "$UNAME_S" = "Darwin" ]; then
    cp "$REPO_ROOT/core/native/build/libkanti.dylib" "$DIR/kanti_tts/native/"
  else
    cp "$REPO_ROOT/core/native/build/libkanti.so" "$DIR/kanti_tts/native/"
  fi
fi

rm -f "$DIR/dist/kanti_tts-1.0.1.zip"
(cd "$DIR/kanti_tts" && zip -rq "$DIR/dist/kanti_tts-1.0.1.zip" . -x "*/__pycache__/*" "*.pyc")
ls -lh "$DIR/dist/kanti_tts-1.0.1.zip"
