#!/bin/sh
# Needs haxe, haxelib with hxcpp, a C++ compiler, and playwright for the browser part.
set -eu
cd "$(dirname "$0")/.."
data=test; [ -f test/sentences.txt ] || data=../test
rm -rf build && mkdir -p build
python3 pack.py build/kanti-tts.zip
haxelib install build/kanti-tts.zip --always
haxe -p test -m Test -L kanti-tts -r $data/sentences.txt@sentences -r $data/expected.txt@expected --js build/test.js
haxe -p test -m Test -L kanti-tts -r $data/sentences.txt@sentences -r $data/expected.txt@expected -D HXCPP_QUIET --cpp build/cpp
build/cpp/Test
python3 test/web.py build/test.js
