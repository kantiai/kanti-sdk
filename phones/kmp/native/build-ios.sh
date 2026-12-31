#!/bin/sh
# Compiles the engine for one Apple system. Use: build-ios.sh iphoneos arm64-apple-ios13.0 folder
set -eu
cd "$(dirname "$0")"
mkdir -p "$3"
for file in kt g2p; do
  xcrun --sdk "$1" clang -target "$2" -O3 -std=c99 -ffp-contract=off -fno-fast-math -Iengine \
    '-DKT_WEIGHTS="kt_weights.h"' -c "engine/$file.c" -o "$3/$file.o"
done
xcrun libtool -static -o "$3/libkanti_kmp.a" "$3/kt.o" "$3/g2p.o"
