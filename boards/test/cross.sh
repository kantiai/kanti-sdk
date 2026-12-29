#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
: "${LLVM_BIN:=/opt/homebrew/opt/llvm/bin}"
d=$(mktemp -d "${TMPDIR:?}/objects.XXXXXXXX")
trap 'rm -rf "$d"' EXIT
s=arduino/KantiTTS/src
build() {
  echo "$1"
  shift
  for src in voice.c kanti.c engine/g2p.c rv.S; do
    "$LLVM_BIN/clang" "$@" -ffreestanding -fno-fast-math -ffp-contract=off -fwrapv -fno-strict-aliasing -O2 -Itest/freestanding -I"$s" '-DKT_WEIGHTS="kt_weights.h"' -c "$s/$src" -o "$d/${src##*/}.o"
  done
  /opt/homebrew/opt/lld/bin/ld.lld --threads=1 -r "$d"/*.o -o "$d/sdk.elf"
  "$LLVM_BIN/llvm-size" "$d/sdk.elf"
  "$LLVM_BIN/llvm-nm" -u "$d/sdk.elf"
}
build C3 --target=riscv32-none-elf -march=rv32imc_zicsr_zifencei -mabi=ilp32 -DCONFIG_IDF_TARGET_ESP32C3
build P4 --target=riscv32-none-elf -march=rv32imafc -mabi=ilp32f
build Pico2 --target=arm-none-eabi -mcpu=cortex-m33 -mthumb
build Pico2-RV --target=riscv32-none-elf -march=rv32imac_zba_zbb_zbs -mabi=ilp32
build M7 --target=arm-none-eabi -mcpu=cortex-m7 -mthumb

