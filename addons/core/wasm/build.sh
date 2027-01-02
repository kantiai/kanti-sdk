#!/bin/sh
set -eu

REPO_ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
WASM_CLANG="${WASM_CLANG:-/opt/homebrew/opt/llvm/bin/clang}"
if [ ! -x "$WASM_CLANG" ]; then
  WASM_CLANG="$(command -v clang)"
fi

(cd "$REPO_ROOT" && shasum -a 256 -c SHA256SUMS >/dev/null)

mkdir -p "$REPO_ROOT/core/wasm/build"

# kanti.wasm runs everywhere. kanti-simd.wasm is the same voice, faster, for everything with WebAssembly SIMD:
# Node 16.4, Chrome 91, Firefox 89, Safari 16.4 and later. Both give the same samples.
build() {
  name=$1
  shift
  "$WASM_CLANG" \
    --target=wasm32 \
    -nostdlib \
    -ffreestanding \
    -std=c99 \
    "$@" \
    -flto \
    -mbulk-memory \
    -ffp-contract=off \
    -fno-fast-math \
    '-DKT_WEIGHTS="kt_weights.h"' \
    -I"$REPO_ROOT/engine" \
    -I"$REPO_ROOT/core/wasm/bare" \
    "$REPO_ROOT/engine/kt.c" \
    "$REPO_ROOT/engine/g2p.c" \
    "$REPO_ROOT/core/wasm/kanti_wasm.c" \
    "$REPO_ROOT/core/wasm/bare/string.c" \
    -Wl,--no-entry,--strip-all,--export-memory,-z,stack-size=262144 \
    -o "$REPO_ROOT/core/wasm/build/$name"
}
build kanti.wasm -Oz
build kanti-simd.wasm -O3 -msimd128

ls -lh "$REPO_ROOT"/core/wasm/build/*.wasm
