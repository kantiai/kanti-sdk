#!/bin/bash
set -eu
mkdir -p native/bin
cc -arch arm64 -arch x86_64 -dynamiclib -std=c99 -O3 -Iengine -ffp-contract=off -fno-fast-math '-DKT_WEIGHTS="kt_weights.h"' engine/kt.c engine/g2p.c native/voice.c -o native/bin/libkanti.dylib
bash native/cross.sh native/bin
