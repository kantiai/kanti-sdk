#!/bin/bash
# Speaks 50 sentences on an emulated Cortex-M7. Needs QEMU, the target thumbv7em-none-eabihf and
# arm-none-eabi-gcc, or clang: CC_thumbv7em_none_eabihf=clang AR_thumbv7em_none_eabihf=llvm-ar
set -euo pipefail
cd "$(dirname "$0")"
out=$(mktemp -d "${TMPDIR:-/tmp}/kanti-rust.XXXXXX")
trap 'rm -rf "$out"' EXIT
for part in 1 2; do
  PART=$part cargo build --release
  cp "${CARGO_TARGET_DIR:-target}/thumbv7em-none-eabihf/release/qemu" "$out/$part.elf"
done
for part in 1 2; do
  timeout 600 qemu-system-arm -machine mps2-an500 -semihosting -nographic -monitor none -serial null -kernel "$out/$part.elf" > "$out/$part.txt" 2>&1 &
done
wait
cat "$out"/?.txt
[ "$(cat "$out"/?.txt | grep -c '^25 of 25 sentences match')" = 2 ]
echo "50 of 50 sentences match on a Cortex-M7, sample for sample"
