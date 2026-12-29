#!/bin/sh
set -eu

REPO_ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
WASM_CLANG="${WASM_CLANG:-/opt/homebrew/opt/llvm/bin/clang}"
if [ ! -x "$WASM_CLANG" ]; then
  WASM_CLANG="$(command -v clang)"
fi

(cd "$REPO_ROOT" && shasum -a 256 -c SHA256SUMS >/dev/null)

mkdir -p "$REPO_ROOT/core/wasm/build"

"$WASM_CLANG" \
  --target=wasm32 \
  -nostdlib \
  -ffreestanding \
  -std=c99 \
  -Oz \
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
  -o "$REPO_ROOT/core/wasm/build/kanti.wasm"

ls -lh "$REPO_ROOT/core/wasm/build/kanti.wasm"
