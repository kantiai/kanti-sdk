#!/bin/bash
set -eu
mkdir -p native/build/plugin
c++ -std=c++14 -O2 -bundle -undefined dynamic_lookup -I"$LUA51" native/lua.cpp native/build/libkanti.a -o native/build/kanti_native.so
cp native/build/kanti_native.so native/build/plugin/kanti.so
for p in solar2d love defold; do
  cp native/kanti.lua "$p/"
  bash "$p/test/run.sh"
done
cp native/build/kanti_native.so love/
mkdir -p solar2d/plugin
cp native/build/plugin/kanti.so solar2d/plugin/
