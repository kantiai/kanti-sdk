#!/bin/bash
# The ESP-IDF component on a desktop: both halves of the voice on two threads, 50 sentences against the reference.
# With XTENSA and RISCV set to the Espressif gcc programs (and SIZE, NM to matching tools) it also compiles the vector code for ESP32-S3 and ESP32-P4.
set -euo pipefail
cd "$(dirname "$0")/../.."
d=$(mktemp -d "${TMPDIR:?}/kanti-idf.XXXXXXXX")
trap 'rm -rf "$d"' EXIT
s=arduino/KantiTTS/src
opts=(-O2 -std=gnu99 -ffp-contract=off -fno-fast-math -fwrapv -fno-strict-aliasing '-DKT_WEIGHTS="kt_weights.h"' -I"$s" -Itest/idf)
cc=${CC:-cc}
"$cc" "${opts[@]}" -x c -Dkt_say=reference -Dkt_init=ref_init -Dkt_ids=ref_ids -Dkt_speed=ref_speed -c "$s/engine/kt.c.inc" -o "$d/ref.o"
for extra in "" -DKT_PSRAM_UNPACK; do
  for f in voice.c kanti.c dual.c engine/g2p.c; do "$cc" "${opts[@]}" ${SANITIZE:-} -DESP_PLATFORM -DKT_DUAL $extra -c "$s/$f" -o "$d/$(basename "$f").o"; done
  "${CXX:-c++}" -std=c++14 -O2 ${SANITIZE:-} -I"$s" test/check.cpp "$d"/*.o -o "$d/check" -pthread
  echo "two threads $extra"; "$d/check"
done
build() {
  echo "$1"; cc=$2; shift 2
  for f in voice.c kanti.c dual.c engine/g2p.c rv.S; do "$cc" -O2 -ffp-contract=off -fwrapv -fno-strict-aliasing -I"$s" -Itest/idf '-DKT_WEIGHTS="kt_weights.h"' -DESP_PLATFORM -DKT_DUAL "$@" -c "$s/$f" -o "$d/chip-$(basename "$f").o"; done
  "${SIZE:-size}" "$d"/chip-*.o
  "${NM:-nm}" -u "$d"/chip-*.o | sed -n 's/^ *U //p' | sort -u | tr '\n' ' '; echo
}
if [ -n "${XTENSA:-}" ]; then build ESP32-S3 "$XTENSA" -mlongcalls -DCONFIG_IDF_TARGET_ESP32S3 -DKT_PIE; fi
if [ -n "${RISCV:-}" ]; then
  p4=(-march=rv32imafc_zicsr_zifencei_xesppie -mabi=ilp32f -DCONFIG_IDF_TARGET_ESP32P4 -DKT_PIE_P4)
  build ESP32-P4 "$RISCV" "${p4[@]}"
  build "ESP32-P4 with PSRAM" "$RISCV" "${p4[@]}" -DKT_PSRAM_UNPACK -DKT_RAM_ATTR=EXT_RAM_BSS_ATTR -include esp_attr.h
fi
