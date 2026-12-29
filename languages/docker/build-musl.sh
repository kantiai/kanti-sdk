#!/bin/sh
# Cross-compile static Linux musl kanti-server binaries (x86_64 and aarch64) using Zig.
set -eu

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
OUT_DIR="${1:-$SCRIPT_DIR/dist}"
ZIG="${ZIG:-zig}"

mkdir -p "$OUT_DIR"
SRCS="$REPO_ROOT/server/kanti_server.c $REPO_ROOT/c/src/kanti_lib.c $REPO_ROOT/engine/kt.c $REPO_ROOT/engine/g2p.c"
FLAGS="-O3 -std=c99 -ffp-contract=off -static -s -I$REPO_ROOT/c/include -I$REPO_ROOT/engine -DKT_WEIGHTS=\"kt_weights.h\""

"$ZIG" cc -target x86_64-linux-musl $FLAGS $SRCS -lm -lpthread -o "$OUT_DIR/kanti-server-linux-amd64"
"$ZIG" cc -target aarch64-linux-musl $FLAGS $SRCS -lm -lpthread -o "$OUT_DIR/kanti-server-linux-arm64"
ls -lh "$OUT_DIR"/kanti-server-linux-*
