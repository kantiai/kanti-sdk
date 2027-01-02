#!/bin/sh
# Build go/kanti.wasm (WASI reactor) using Zig so CGO_ENABLED=0 works via wazero, which runs its SIMD fast path.
set -eu
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
ZIG="${ZIG:-zig}"

"$ZIG" cc -target wasm32-wasi -O3 -msimd128 -std=c99 -ffp-contract=off \
  -mexec-model=reactor -Wl,--strip-debug \
  -Wl,--export=kanti_wasm_init \
  -Wl,--export=kanti_wasm_alloc \
  -Wl,--export=kanti_wasm_free \
  -Wl,--export=kanti_wasm_stream \
  -I"$REPO_ROOT/engine" '-DKT_WEIGHTS="kt_weights.h"' \
  "$SCRIPT_DIR/wasm_src/kanti_wasm.c" "$REPO_ROOT/engine/kt.c" "$REPO_ROOT/engine/g2p.c" \
  -lm -o "$SCRIPT_DIR/kanti.wasm"
ls -lh "$SCRIPT_DIR/kanti.wasm"
