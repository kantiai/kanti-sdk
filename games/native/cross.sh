#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
export PATH="${LLVM:-/opt/homebrew/opt/llvm}/bin:$PATH"
out=$1
shift
ccargs=(-std=c99 -O3 -ffp-contract=off -fno-fast-math -ffreestanding -nostdlib -fvisibility=hidden -Inative/bare -Iengine '-DKT_WEIGHTS="kt_weights.h"' engine/kt.c engine/g2p.c native/voice.c native/bare/string.c)
mkdir -p "$out"
clang --target=x86_64-linux-gnu -fuse-ld=lld -shared -fPIC -Wl,-z,defs "${ccargs[@]}" "$@" -o "$out/libkanti.so"
clang --target=x86_64-pc-windows-msvc -fuse-ld=lld -shared -Wl,/noentry,/noimplib "${ccargs[@]}" "$@" native/probe.s -o "$out/kanti.dll"
