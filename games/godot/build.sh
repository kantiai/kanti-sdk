#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
case ${TARGET:-$(uname)} in
 Darwin) flags="-arch arm64 -arch x86_64 -dynamiclib"; file=libkanti.dylib ;;
 Linux) flags="-shared -fPIC"; file=libkanti.so ;;
 Windows) flags="-shared"; file=kanti.dll ;;
esac
${CC:-cc} $flags -std=c99 -O3 -ffp-contract=off -fno-fast-math -Iengine '-DKT_WEIGHTS="kt_weights.h"' engine/kt.c engine/g2p.c native/voice.c godot/src/extension.c -o godot/addons/kanti/bin/$file
