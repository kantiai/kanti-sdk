#!/bin/bash
set -eu
j=${JAVA_HOME:-/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home}
export PATH="$j/bin:$PATH"
mkdir -p native/bin
cc -arch arm64 -arch x86_64 -dynamiclib -std=c99 -O3 -ffp-contract=off -fno-fast-math -Iengine '-DKT_WEIGHTS="kt_weights.h"' -I"$j/include" -I"$j/include/darwin" engine/kt.c engine/g2p.c native/voice.c native/java/bridge.c -o native/bin/libkantijni.dylib
bash native/cross.sh native/build/jni -Inative/java/bare -I"$j/include" -I"$j/include/darwin" native/java/bridge.c
cp native/build/jni/kanti.dll native/bin/kantijni.dll
cp native/build/jni/libkanti.so native/bin/libkantijni.so
/opt/homebrew/opt/llvm/bin/llvm-nm -D native/bin/libkantijni.so | grep Java_io_kantiai_Voice_render
/opt/homebrew/opt/llvm/bin/llvm-readobj --coff-exports native/bin/kantijni.dll | grep Java_io_kantiai_Voice_render
for p in libgdx fabric; do
  o=$p/build
  mkdir -p "$o/classes/native"
  cp native/bin/*jni* "$o/classes/native/"
  javac --release 17 -cp "$FABRIC_LOADER" -d "$o/classes" native/java/io/kantiai/Voice.java "$p"/*.java
  cp NOTICE LICENSE CMUDICT-LICENSE "$o/classes"
  if [ "$p" = fabric ]; then cp fabric/fabric.mod.json "$o/classes"; fi
  jar cf "$p/kanti-tts.jar" -C "$o/classes" .
  javac --release 17 -cp "$p/kanti-tts.jar" -d "$o" native/java/Proof.java
  sh "$p/test/run.sh"
done
