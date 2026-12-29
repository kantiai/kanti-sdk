#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
: "${LLVM_BIN:=/opt/homebrew/opt/llvm/bin}"
export CC="$LLVM_BIN/clang" AR="$LLVM_BIN/llvm-ar"
export CFLAGS="--target=thumbv7em-none-eabihf -mcpu=cortex-m7 -mthumb -ffreestanding -I$PWD/test/freestanding"
target=thumbv7em-none-eabihf
cargo build -j1 --offline --manifest-path dist/rust/Cargo.toml --target "$target" --release
libdir=dist/rust/target/$target/release
rustc --edition 2021 --target "$target" --crate-type lib rust/example/hello.rs \
  --extern "kanti_tts_embedded=$libdir/libkanti_tts_embedded.rlib" -L "dependency=$libdir/deps" --out-dir "$libdir"
echo "Cortex-M7 libraries and sink example built"
