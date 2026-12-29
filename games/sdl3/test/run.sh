#!/bin/sh
set -eu
mkdir -p sdl3/build
for f in test example; do
  c++ -std=c++17 sdl3/$f/main.cpp native/build/libkanti.a $(pkg-config --cflags --libs sdl3) -o sdl3/build/$f
done
sdl3/build/test
SDL_AUDIO_DRIVER=dummy sdl3/build/example
