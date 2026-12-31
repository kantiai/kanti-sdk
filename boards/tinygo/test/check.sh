#!/bin/sh
# Builds for each board, then speaks the 50 reference sentences on a Cortex-M4 in QEMU.
set -eu
cd "$(dirname "$0")/.."
out=$(mktemp -d "${TMPDIR:-/tmp}/kanti-tinygo.XXXXXX")
trap 'rm -rf "$out"' EXIT
for board in pico2 teensy41 nucleo-h753zi; do
  echo "$board"
  tinygo build -target=$board -opt=2 -stack-size=16kb -size=short -o "$out/$board.elf" ./test/size
done
(cd example && tinygo build -target=pico2 -opt=2 -stack-size=16kb -o "$out/hello.uf2" .)
cp test/sentences.txt test/expected.txt test/qemu/
for part in 1 2; do
  tinygo build -target=test/qemu/target.json -opt=2 -ldflags="-X main.part=$part" -o "$out/$part.elf" ./test/qemu
done
for part in 1 2; do
  timeout 600 qemu-system-arm -machine mps2-an386 -semihosting -nographic -monitor none -serial null -kernel "$out/$part.elf" > "$out/$part.txt" 2>&1 &
done
wait
cat "$out/1.txt" "$out/2.txt"
[ "$(cat "$out/1.txt" "$out/2.txt" | grep -c '^25 of 25 sentences match')" = 2 ]
echo "50 of 50 sentences match, sample for sample"
