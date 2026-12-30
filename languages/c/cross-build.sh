#!/bin/sh
# Cross-compile libkanti (shared + static) for macOS, Linux (glibc & musl), and Windows using Zig.
# Usage: ZIG=/path/to/zig ./c/cross-build.sh [output_dir]
set -eu

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
OUT_ROOT="${1:-$SCRIPT_DIR/dist}"
ZIG="${ZIG:-zig}"

if ! command -v "$ZIG" >/dev/null 2>&1; then
    echo "error: zig not found (set ZIG=/path/to/zig)" >&2
    exit 1
fi

VERSION="1.0.1"
ABI_VERSION="1"
SRCS="$SCRIPT_DIR/src/kanti_lib.c $REPO_ROOT/engine/kt.c $REPO_ROOT/engine/g2p.c"
COMMON_FLAGS="-O3 -std=c99 -ffp-contract=off -I$SCRIPT_DIR/include -I$REPO_ROOT/engine -DKT_WEIGHTS=\"kt_weights.h\""

build_unix() {
    target="$1"
    label="$2"
    ext="$3"
    dir="$OUT_ROOT/$label"
    mkdir -p "$dir"

    if [ "$ext" = "dylib" ]; then
        shared_flags="-dynamiclib -Wl,-install_name,@rpath/libkanti.${ABI_VERSION}.dylib -Wl,-headerpad_max_install_names"
        out_shared="$dir/libkanti.${VERSION}.dylib"
    else
        shared_flags="-shared -Wl,-soname,libkanti.so.${ABI_VERSION}"
        out_shared="$dir/libkanti.so.${VERSION}"
    fi

    echo "Building $label ($target)..."
    "$ZIG" cc -target "$target" $COMMON_FLAGS -fPIC -fvisibility=hidden $shared_flags $SRCS -lm -lpthread -o "$out_shared"
    "$ZIG" cc -target "$target" $COMMON_FLAGS -fPIC -c "$SCRIPT_DIR/src/kanti_lib.c" -o "$dir/kanti_lib.o"
    "$ZIG" cc -target "$target" $COMMON_FLAGS -fPIC -c "$REPO_ROOT/engine/kt.c" -o "$dir/kt.o"
    "$ZIG" cc -target "$target" $COMMON_FLAGS -fPIC -c "$REPO_ROOT/engine/g2p.c" -o "$dir/g2p.o"
    "$ZIG" ar rcs "$dir/libkanti.a" "$dir/kanti_lib.o" "$dir/kt.o" "$dir/g2p.o"
    rm -f "$dir"/*.o

    cp "$SCRIPT_DIR/include/kanti.h" "$REPO_ROOT/LICENSE" "$REPO_ROOT/NOTICE" "$REPO_ROOT/CMUDICT-LICENSE" "$dir/"
}

build_windows() {
    target="$1"
    label="$2"
    dir="$OUT_ROOT/$label"
    mkdir -p "$dir"

    echo "Building $label ($target)..."
    "$ZIG" cc -target "$target" $COMMON_FLAGS -DKANTI_BUILDING_DLL -shared $SRCS \
        -Wl,--out-implib,"$dir/libkanti.dll.a" -o "$dir/kanti.dll"
    "$ZIG" cc -target "$target" $COMMON_FLAGS -c "$SCRIPT_DIR/src/kanti_lib.c" -o "$dir/kanti_lib.o"
    "$ZIG" cc -target "$target" $COMMON_FLAGS -c "$REPO_ROOT/engine/kt.c" -o "$dir/kt.o"
    "$ZIG" cc -target "$target" $COMMON_FLAGS -c "$REPO_ROOT/engine/g2p.c" -o "$dir/g2p.o"
    "$ZIG" ar rcs "$dir/libkanti.a" "$dir/kanti_lib.o" "$dir/kt.o" "$dir/g2p.o"
    rm -f "$dir"/*.o

    cp "$SCRIPT_DIR/include/kanti.h" "$REPO_ROOT/LICENSE" "$REPO_ROOT/NOTICE" "$REPO_ROOT/CMUDICT-LICENSE" "$dir/"
}

build_unix "aarch64-macos"         "macos-arm64"        "dylib"
build_unix "x86_64-macos"          "macos-x86_64"       "dylib"
build_unix "x86_64-linux-gnu"      "linux-glibc-x86_64" "so"
build_unix "aarch64-linux-gnu"     "linux-glibc-arm64"  "so"
build_unix "x86_64-linux-musl"     "linux-musl-x86_64"  "so"
build_unix "aarch64-linux-musl"    "linux-musl-arm64"   "so"
build_windows "x86_64-windows-gnu" "windows-x86_64"
build_windows "x86-windows-gnu"    "windows-x86"

echo "Cross-build complete in $OUT_ROOT"
ls -lh "$OUT_ROOT"/*/*kanti*
