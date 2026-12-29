#!/bin/bash
set -eu
base=${1:-$(cd .. && pwd)}
mkdir -p "$base"/{Mac,Linux,Win64} build
args=(-std=c99 -O3 -ffp-contract=off -fno-fast-math -Iengine '-DKT_WEIGHTS="kt_weights.h"' -c)
for target in arm64 x86_64 x86_64-linux-gnu x86_64-pc-windows-msvc; do
  case "$target" in
    arm64|x86_64) c=(cc -arch "$target"); lib=build/$target.a;;
    *gnu) c=(/opt/homebrew/opt/llvm/bin/clang --target=$target -fPIC -ffreestanding -Inative/bare); lib=$base/Linux/libkanti.a;;
    *msvc) c=(/opt/homebrew/opt/llvm/bin/clang --target=$target -ffreestanding -Inative/bare); lib=$base/Win64/kanti.lib;;
  esac
  for f in engine/kt.c engine/g2p.c native/voice.c; do
    "${c[@]}" "${args[@]}" "$f" -o "build/$(basename "$f").o"
  done
  /opt/homebrew/opt/llvm/bin/llvm-ar rcs "$lib" build/*.o
done
lipo -create build/{arm64,x86_64}.a -output "$base/Mac/libkanti.a"
