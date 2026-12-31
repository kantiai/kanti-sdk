#!/bin/sh
# LOVE is the LÖVE program, for example love.app/Contents/MacOS/love. Runs from a folder and from a .love file.
set -eu
cd "$(dirname "$0")/.."
data=test; [ -f test/sentences.txt ] || data=../test
bin=kanti/bin; [ -d kanti/bin ] || bin=../native/bin
rm -rf build && mkdir -p build/game/kanti/bin
cp kanti/*.lua build/game/kanti/
cp $bin/kanti.dll $bin/libkanti.dylib $bin/libkanti.so build/game/kanti/bin/
cp test/headless/*.lua $data/sentences.txt $data/expected.txt build/game/
"$LOVE" build/game
(cd build/game && python3 -c "import shutil; shutil.make_archive('../game', 'zip', '.')") && mv build/game.zip build/game.love
"$LOVE" build/game.love
