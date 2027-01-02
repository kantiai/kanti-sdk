#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
shasum -a 256 -c SHA256SUMS
mkdir -p npm/build/engine
# The relaxed build takes the engine as it is, with one more matrix loop in front of the one for plain SIMD
cp engine/* npm/src/kt_relaxed.inc npm/build/engine/
awk '/^#elif defined\(__wasm__\)$/ { print "#elif defined(__wasm_relaxed_simd__)\n#include \"kt_relaxed.inc\""; n++ } { print } END { exit n != 1 }' engine/kt_fast.inc > npm/build/engine/kt_fast.inc
for tier in scalar simd128 relaxed; do
  engine=engine
  case "$tier" in
    scalar) flags="-Oz";;
    simd128) flags="-O3 -msimd128";;
    relaxed) flags="-O3 -msimd128 -mrelaxed-simd"; engine=npm/build/engine;;
  esac
  ${CLANG:-clang} --target=wasm32 -nostdlib -ffreestanding -std=c99 $flags -flto -mbulk-memory \
  -ffp-contract=off -fno-fast-math '-DKT_WEIGHTS="kt_weights.h"' -I$engine -Ibridge/bare \
  $engine/kt.c $engine/g2p.c bridge/voice.c bridge/bare/string.c \
  -Wl,--no-entry,--strip-all,--compress-relocations,--export=voice_init,--export=voice_speed,--export=render,--export=__heap_base,--export-memory,-z,stack-size=262144 \
  -o "npm/build/$tier.wasm"
done
cp LICENSE NOTICE CMUDICT-LICENSE npm/
cd npm && node embed.mjs
