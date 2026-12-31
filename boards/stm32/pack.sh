#!/bin/bash
# Makes KantiAI.Kanti_TTS.<version>.pack for Keil MDK, STM32CubeMX and STM32CubeIDE. Use: pack.sh folder
set -euo pipefail
cd "$(dirname "$0")"
[ -e src/voice.c ] || { echo "Run engine/package.sh stm32 first and use dist/stm32/pack.sh" >&2; exit 1; }
version=$(sed -n 's/.*<release version="\([^"]*\)".*/\1/p' KantiAI.Kanti_TTS.pdsc | head -1)
mkdir -p "$1"
out="$(cd "$1" && pwd)/KantiAI.Kanti_TTS.$version.pack"
rm -f "$out"
zip -qr "$out" KantiAI.Kanti_TTS.pdsc README.md LICENSE NOTICE CMUDICT-LICENSE src example
cp KantiAI.Kanti_TTS.pdsc "$1/"
echo "$out"
