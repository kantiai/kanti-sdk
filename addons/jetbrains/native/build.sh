#!/bin/sh
# Builds the voice for macOS, Linux and Windows into build/native. Needs Zig 0.14.1 and any JDK (for jni.h).
set -eu
cd "$(dirname "$0")/.."
[ -d engine ] && E=engine || E=../engine
[ -f native/kanti_lib.c ] && L=native || L=../core/native
J="${JAVA_HOME:?set JAVA_HOME}/include"
MD="$J/linux"; [ -d "$MD" ] || MD="$J/darwin"
one() { # folder, zig target, file name, jni_md.h folder, flags
  mkdir -p "build/native/$1"
  # shellcheck disable=SC2086
  "${ZIG:-zig}" cc -target "$2" -O3 -std=c99 -ffp-contract=off -fno-fast-math -s -DKT_WEIGHTS='"kt_weights.h"' \
    -I"$E" -I"$L" -I"$J" -I"$4" $5 native/kanti_jni.c "$L/kanti_lib.c" "$E/kt.c" "$E/g2p.c" -o "build/native/$1/$3"
}
rm -rf build/native
one darwin-arm64   aarch64-macos           libkanti_jni.dylib "$MD" "-fPIC -dynamiclib"
one darwin-x86_64  x86_64-macos            libkanti_jni.dylib "$MD" "-fPIC -dynamiclib"
one linux-x86_64   x86_64-linux-gnu.2.28   libkanti_jni.so    "$MD" "-fPIC -shared -lpthread -lm"
one linux-aarch64  aarch64-linux-gnu.2.28  libkanti_jni.so    "$MD" "-fPIC -shared -lpthread -lm"
one windows-x86_64 x86_64-windows-gnu      kanti_jni.dll      "$L/jni_win" "-shared -DKANTI_STATIC"
find build/native \( -name '*.pdb' -o -name '*.lib' \) -delete
ls -l build/native/*
