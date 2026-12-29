#!/bin/sh
set -eu
mkdir -p raylib/build
for f in test example; do
  c++ -std=c++17 raylib/$f/main.cpp native/build/libkanti.a -I"$RAYLIB/include" -L"$RAYLIB/lib" -lraylib -Wl,-rpath,"$RAYLIB/lib" -o raylib/build/$f
done
raylib/build/test
