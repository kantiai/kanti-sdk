#!/bin/bash
set -eu
out=defold/build
mkdir -p "$out"
unzip -oq defold/kanti-tts.zip -d "$out"
src=$out/kanti-tts/kanti/src
for f in "$src"/*.c; do
  # Defold itself builds every source file as C++.
  c++ -x c++ -std=c++17 -O3 -fno-fast-math -ffp-contract=off -I"$src" -c "$f" -o "$out/$(basename "$f").o"
done
c++ -std=c++17 -O2 -fno-fast-math -ffp-contract=off -I"$DMSDK" -c "$src/kanti.cpp" -o "$out/kanti.o"
ar rcs "$out/libkanti.a" "$out"/*.o
cc native/test.c "$out/libkanti.a" -o "$out/check"
"$out/check" <test/sentences.txt >"$out/result.txt"
cmp test/expected.txt "$out/result.txt"
echo "Defold SDK extension archive built. Packaged C 50/50."
if [ -n "${LUA51:-}" ]; then
  LUA_PATH="$out/kanti-tts/?.lua" LUA_CPATH='native/build/?.so' "$LUA51/lua" defold/test/load.lua
fi
