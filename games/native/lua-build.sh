#!/bin/bash
set -eu
mkdir -p native/build
c++ -std=c++14 -O2 -bundle -undefined dynamic_lookup -I"$LUA51" native/lua.cpp native/build/libkanti.a -o native/build/kanti_native.so
# The plugin files of Solar2D come from native/solar2d.sh.
for p in solar2d defold; do
  cp native/kanti.lua "$p/"
  bash "$p/test/run.sh"
done
