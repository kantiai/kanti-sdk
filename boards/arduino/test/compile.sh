#!/bin/bash
# Run with the desired board core installed. One build at a time.
set -euo pipefail
cd "$(dirname "$0")/../.."
lib="$PWD/arduino/KantiTTS"
compile() {
    local board=$1 sketch=$2
    echo "$board  $sketch"
    arduino-cli compile -j 1 --library "$lib" -b "$board" \
        --build-property 'compiler.c.extra_flags=-ffp-contract=off -fno-fast-math -fwrapv -fno-strict-aliasing' \
        "$sketch"
}
serial() { compile "$1" "$lib/examples/HelloSerial"; }
if [ "$#" = 0 ]; then set -- s3 c3 psram nano classic p4 pico teensy stm32; fi
for board in "$@"; do
    case "$board" in
        s3|c3)
            for sketch in HelloSerial HelloSpeaker SDCardWav; do
                compile "esp32:esp32:esp32$board" "$lib/examples/$sketch"
            done ;;
        psram)
            serial esp32:esp32:esp32s3:PSRAM=enabled,FlashSize=8M
            serial esp32:esp32:esp32s3:PSRAM=opi,FlashSize=16M ;;
        nano) serial esp32:esp32:nano_nora ;;
        classic) serial esp32:esp32:esp32wrover ;;
        p4) serial esp32:esp32:esp32p4:ChipVariant=postv3 ;;
        pico)
            serial rp2040:rp2040:rpipico2:arch=arm
            serial rp2040:rp2040:rpipico2:arch=riscv ;;
        teensy)
            serial teensy:avr:teensy41
            compile teensy:avr:teensy41 teensy/example/HelloTeensy ;;
        stm32) serial STMicroelectronics:stm32:Nucleo_144:pnum=NUCLEO_H743ZI2 ;;
        *) echo "Unknown board group $board" >&2; exit 1 ;;
    esac
done
