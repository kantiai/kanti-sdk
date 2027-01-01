#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
shasum -a 256 -c SHA256SUMS
mkdir -p npm/build
for tier in scalar simd128 relaxed; do
  case "$tier" in
    scalar) flags="-Oz";;
    simd128) flags="-O3 -msimd128 -DKT_WASM_FAST=2";;
    relaxed) flags="-O3 -msimd128 -mrelaxed-simd -DKT_WASM_FAST=2";;
  esac
  ${CLANG:-clang} --target=wasm32 -nostdlib -ffreestanding -std=c99 $flags -flto -mbulk-memory \
  -ffp-contract=off -fno-fast-math '-DKT_WEIGHTS="kt_weights.h"' -Iengine -Ibridge/bare \
  engine/kt.c engine/g2p.c bridge/voice.c bridge/bare/string.c \
  -Wl,--no-entry,--strip-all,--compress-relocations,--export=voice_init,--export=voice_speed,--export=render,--export=__heap_base,--export-memory,-z,stack-size=262144 \
  -o "npm/build/$tier.wasm"
done
cp LICENSE NOTICE CMUDICT-LICENSE npm/
cd npm && node embed.mjs
