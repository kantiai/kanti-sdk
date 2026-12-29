#!/bin/sh
set -eu
DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
REPO_ROOT="$(CDPATH= cd -- "$DIR/.." && pwd)"
CROSS="$REPO_ROOT/core/native/build/cross"

rm -rf "$DIR/kanti_jupyter/native"
mkdir -p "$DIR/kanti_jupyter/native"
cp "$REPO_ROOT/LICENSE" "$REPO_ROOT/NOTICE" "$REPO_ROOT/CMUDICT-LICENSE" "$DIR/"

if [ -d "$CROSS" ]; then
  for plat in darwin-arm64 darwin-x86_64 linux-x86_64 linux-aarch64 windows-x86_64; do
    if [ -d "$CROSS/$plat" ]; then
      mkdir -p "$DIR/kanti_jupyter/native/$plat"
      for f in libkanti.dylib libkanti.so kanti.dll; do
        [ -f "$CROSS/$plat/$f" ] && cp "$CROSS/$plat/$f" "$DIR/kanti_jupyter/native/$plat/"
      done
    fi
  done
else
  if [ "$(uname -s)" = "Darwin" ]; then
    cp "$REPO_ROOT/core/native/build/libkanti.dylib" "$DIR/kanti_jupyter/native/"
  else
    cp "$REPO_ROOT/core/native/build/libkanti.so" "$DIR/kanti_jupyter/native/"
  fi
fi

ls -lh "$DIR/kanti_jupyter/native"/*/* 2>/dev/null || ls -lh "$DIR/kanti_jupyter/native"/*
