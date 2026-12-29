#!/bin/sh
set -eu
# Exercise the source distribution with the desktop compiler.
src=unity/Assets/KantiTiny/Runtime/Plugins/iOS
mkdir -p unity/build
cc -std=c99 -O3 -ffp-contract=off -fno-fast-math "$src/kt.c" "$src/g2p.c" "$src/voice.c" native/test.c -o unity/build/source
unity/build/source <test/sentences.txt >unity/build/source.txt
cmp test/expected.txt unity/build/source.txt
echo "Unity source distribution 50/50 on desktop"
