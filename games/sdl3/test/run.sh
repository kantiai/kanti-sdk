#!/bin/sh
# Needs SDL3 with its pkg-config file.
set -eu
cd "$(dirname "$0")/.."
if [ -d kanti ]; then engine=kanti one=kanti/kanti.c top=.; else engine=../engine one=../native/kanti.c top=..; fi
rm -rf build && mkdir build
flags="$(pkg-config --cflags --libs sdl3) -lm"
cc -std=c99 -O2 -I$engine -c $one -o build/kanti.o
cc -std=c99 -Wall test/check.c build/kanti.o $flags -o build/check
cc -std=c99 -Wall example/hello.c build/kanti.o $flags -o build/hello
c++ -std=c++17 example/captain.cpp build/kanti.o $flags -o build/captain
for f in test example; do c++ -std=c++17 $f/main.cpp build/kanti.o $flags -o build/$f; done
build/check $top/test/sentences.txt $top/test/expected.txt
cpp=$PWD/build/test
(cd $top && "$cpp")
SDL_AUDIO_DRIVER=dummy build/example
SDL_AUDIO_DRIVER=dummy build/hello
