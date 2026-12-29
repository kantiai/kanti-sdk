#!/bin/bash
set -eu
project="$PWD/renpy/build"
mkdir -p "$project/game/python-packages/bin" "$project/saves"
cp renpy/test/game.rpy renpy/example/guide.rpy "$project/game/"
cp native/kanti_voice.py renpy/kanti_renpy.py "$project/game/python-packages/"
cp native/bin/libkanti.dylib "$project/game/python-packages/bin/"
export KANTI_TEST="$PWD/test" KANTI_PROOF="$project/result.txt"
export RENPY_NO_REDIRECT_STDIO=1 RENPY_PATH_TO_SAVES="$project/saves" RENPY_LOG_BASE="$project"
export SDL_AUDIODRIVER=dummy SDL_VIDEODRIVER=dummy
export HOME="$project"
rm -f "$KANTI_PROOF"
cd "$project"
"$RENPY_SDK/lib/py3-mac-universal/python" "$RENPY_SDK/renpy.py" "$project" lint
"$RENPY_SDK/lib/py3-mac-universal/python" "$RENPY_SDK/renpy.py" "$project" kanti_test
grep '50/50' "$KANTI_PROOF"
