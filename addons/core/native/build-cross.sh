#!/bin/sh
set -eu

# Cross-compile Kanti Tiny native shared library and CLI for macOS, Linux, and Windows using Zig.
# Output layout:
#   core/native/build/cross/<os>-<arch>/{libkanti.dylib|libkanti.so|kanti.dll, kanti-tts|kanti-tts.exe}

REPO_ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
NATIVE_DIR="$REPO_ROOT/core/native"
OUT_ROOT="${KANTI_CROSS_OUT:-$NATIVE_DIR/build/cross}"
ZIG="${ZIG:-zig}"

if ! command -v "$ZIG" >/dev/null 2>&1 && [ ! -x "$ZIG" ]; then
  echo "error: zig compiler not found; set ZIG=/path/to/zig" >&2
  exit 1
fi

(cd "$REPO_ROOT" && shasum -a 256 -c SHA256SUMS >/dev/null)

SRCS="$NATIVE_DIR/kanti_lib.c $REPO_ROOT/engine/kt.c $REPO_ROOT/engine/g2p.c"
COMMON_FLAGS="-O3 -std=c99 -ffp-contract=off -fno-fast-math -ffile-prefix-map=$REPO_ROOT=. -s -I$REPO_ROOT/engine -I$NATIVE_DIR -DKT_WEIGHTS=\"kt_weights.h\""

build_target() {
  label="$1"
  zig_target="$2"
  lib_name="$3"
  cli_name="$4"
  shared_flag="$5"
  extra_libs="$6"
  dir="$OUT_ROOT/$label"
  mkdir -p "$dir"

  echo "Building $label ($zig_target)..."
  # Shared library
  # shellcheck disable=SC2086
  "$ZIG" cc -target "$zig_target" $COMMON_FLAGS $shared_flag $SRCS $extra_libs -o "$dir/$lib_name"
  # CLI executable
  # shellcheck disable=SC2086
  "$ZIG" cc -target "$zig_target" $COMMON_FLAGS -DKANTI_STATIC "$NATIVE_DIR/kanti_cli.c" $SRCS $extra_libs -o "$dir/$cli_name"
}

build_target "darwin-arm64"  "aarch64-macos"        "libkanti.dylib" "kanti-tts"     "-fPIC -dynamiclib -Wl,-install_name,@rpath/libkanti.dylib" "-lpthread"
build_target "darwin-x86_64" "x86_64-macos"         "libkanti.dylib" "kanti-tts"     "-fPIC -dynamiclib -Wl,-install_name,@rpath/libkanti.dylib" "-lpthread"
build_target "linux-x86_64"  "x86_64-linux-gnu.2.28"  "libkanti.so"  "kanti-tts"     "-fPIC -shared"     "-lpthread -lm"
build_target "linux-aarch64" "aarch64-linux-gnu.2.28" "libkanti.so"  "kanti-tts"     "-fPIC -shared"     "-lpthread -lm"
build_target "windows-x86_64" "x86_64-windows-gnu"  "kanti.dll"      "kanti-tts.exe" "-shared -DKANTI_BUILD_DLL" "-lshell32"

# Verify host-architecture binary produces 50/50 exact output
"$OUT_ROOT/darwin-arm64/kanti-tts" --lines "$REPO_ROOT/test/sentences.txt" > "$OUT_ROOT/got.txt"
cmp "$OUT_ROOT/got.txt" "$REPO_ROOT/test/expected.txt"
rm -f "$OUT_ROOT/got.txt"
echo "PASS core/native cross-build (5 targets: darwin-arm64, darwin-x86_64, linux-x86_64, linux-aarch64, windows-x86_64; host 50/50 exact)"
ls -lh "$OUT_ROOT"/*/*
