#!/bin/bash
# Exercise the shipped sources with one compiler or test at a time.
set -euo pipefail
cd "$(dirname "$0")/.."
[ "${1:---maxWorkers=1}" = --maxWorkers=1 ] || exit 2
: "${TMPDIR:?Set TMPDIR to private scratch}"
arduino/test/guards.sh
arduino-lint --compliance strict --library-manager submit arduino/KantiTTS
python3 circuitpython/test/check.py
python3 engine/archive.py
rust/package.sh
for pkg in kanti-tts-embedded-sys kanti-tts-embedded; do
  for file in LICENSE NOTICE CMUDICT-LICENSE; do cmp "$file" "dist/rust/$pkg/$file"; done
done
test/run.sh
for pkg in esp-idf platformio pico teensy stm32 zephyr micropython esphome mbed nuttx riot; do
  echo "Checking $pkg"
  diff -qr arduino/KantiTTS/src "dist/$pkg/src"
  case "$pkg" in
    esp-idf|platformio) export PROFILES="KANTI_FLASH KANTI_COMPACT" ;;
    esphome) export PROFILES=KANTI_COMPACT ;;
    *) export PROFILES=KANTI_FLASH ;;
  esac
  "dist/$pkg/test/run.sh"
done
echo "14 ZIPs and 2 Rust source trees assembled. All shared PCM checks passed."
