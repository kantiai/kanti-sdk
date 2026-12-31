#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
dir="$(mktemp -d "${TMPDIR:-$PWD/dist}/godot-check.XXXXXX")"
trap 'rm -rf "$dir"' EXIT
unzip -q dist/kanti-tts-godot.zip -d "$dir/game"
cp -R test "$dir/"
mkdir -p "$dir/game/test"
cp godot/test/*.gd "$dir/game/test/"
cd "$dir/game"
engine=${GODOT:-godot}
# The first import can crash in Godot itself: github.com/godotengine/godot/issues/111645
"$engine" --headless --import || "$engine" --headless --import
"$engine" --headless --quit-after 20000 --script test/proof.gd | tee "$dir/test.log"
grep -q 'PASS 50/50' "$dir/test.log"
"$engine" --headless --max-fps 60 --script test/scene.gd
