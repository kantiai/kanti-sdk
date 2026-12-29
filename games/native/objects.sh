#!/bin/sh
set -eu
mkdir -p native/build
for f in engine/kt.c engine/g2p.c native/voice.c; do
  cc -std=c99 -O3 -Iengine -ffp-contract=off -fno-fast-math '-DKT_WEIGHTS="kt_weights.h"' -fPIC -c "$f" -o "native/build/$(basename "$f").o"
done
ar rcs native/build/libkanti.a native/build/*.c.o
