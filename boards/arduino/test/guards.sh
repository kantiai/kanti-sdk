#!/bin/bash
set -eu
cd "$(dirname "$0")/../.."
log=$(mktemp "${TMPDIR:?}/guard.XXXXXXXX")
trap 'rm -f "$log"' EXIT
for chip in ESP8266 CONFIG_IDF_TARGET_ESP32 CONFIG_IDF_TARGET_ESP32C6 PICO_RP2040 ARDUINO_RASPBERRY_PI_PICO_W STM32F407xx NRF52840_XXAA ARDUINO_ARCH_RENESAS_UNO; do
  if cc -E -x c -D"$chip" arduino/KantiTTS/src/board.h >/dev/null 2>"$log"; then echo "Unexpected acceptance: $chip"; exit 1; fi
  grep -q 'error: .*ESP32-S3' "$log" || { cat "$log"; exit 1; }
done
echo "8 board refusals, 0 failures"
