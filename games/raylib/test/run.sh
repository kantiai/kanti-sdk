#!/bin/sh
# RAYLIB is a raylib release folder with include/ and lib/.
set -eu
cd "$(dirname "$0")/.."
if [ -d kanti ]; then engine=kanti one=kanti/kanti.c top=.; else engine=../engine one=../native/kanti.c top=..; fi
rm -rf build && mkdir build
flags="-I$RAYLIB/include -L$RAYLIB/lib -lraylib -Wl,-rpath,$RAYLIB/lib -lm"
cc -std=c99 -O2 -I$engine -c $one -o build/kanti.o
cc -std=c99 -Wall test/check.c build/kanti.o $flags -o build/check
cc -std=c99 -Wall example/captain.c build/kanti.o $flags -o build/captain
for f in test example; do c++ -std=c++17 $f/main.cpp build/kanti.o $flags -o build/$f; done
build/check $top/test/sentences.txt $top/test/expected.txt
cpp=$PWD/build/test
(cd $top && "$cpp")
