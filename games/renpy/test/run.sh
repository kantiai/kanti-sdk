#!/bin/sh
# RENPY_SDK is an unpacked Ren'Py 8 SDK. Builds a small game around the voice, then lints and runs it without a window.
set -eu
cd "$(dirname "$0")/.."
data=$PWD/test; [ -f "$data/sentences.txt" ] || data=$PWD/../test
bin=$PWD/kanti/bin; [ -d "$bin" ] || bin=$PWD/../native/bin
rm -rf build && mkdir -p build/game build/saves
cp -R kanti example/script.rpy example/captain.png test/check.rpy build/game/
mkdir -p build/game/kanti/bin && cp "$bin/kanti.dll" "$bin/libkanti.dylib" "$bin/libkanti.so" build/game/kanti/bin/
python=$(ls "$RENPY_SDK"/lib/py3-$(uname -s | sed 's/Darwin/mac-universal/;s/Linux/linux-x86_64/')/python)
export KANTI_TEST="$data" KANTI_PROOF="$PWD/build/result.txt" RENPY_PATH_TO_SAVES="$PWD/build/saves" HOME="$PWD/build"
export RENPY_NO_REDIRECT_STDIO=1 SDL_AUDIODRIVER=dummy SDL_VIDEODRIVER=dummy
"$python" "$RENPY_SDK/renpy.py" build lint
rm -f "$KANTI_PROOF"; RENPY_RENDERER=sw "$python" "$RENPY_SDK/renpy.py" build
cat "$KANTI_PROOF"
