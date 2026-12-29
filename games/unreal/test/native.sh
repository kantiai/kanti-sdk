#!/bin/sh
set -eu
mkdir -p unreal/build
cc native/test.c unreal/Kanti/Source/ThirdParty/Mac/libkanti.a -o unreal/build/test
unreal/build/test <test/sentences.txt >unreal/build/got
cmp test/expected.txt unreal/build/got
echo "Mac archive 50/50"
