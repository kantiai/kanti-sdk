#!/bin/sh
set -eu

DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
REPO_ROOT="$(CDPATH= cd -- "$DIR/.." && pwd)"
JAVA_HOME="${JAVA_HOME:-/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home}"
ZIG="${ZIG:-$(command -v zig 2>/dev/null || true)}"

mkdir -p "$DIR/build/classes" "$DIR/build/test-classes" "$DIR/library"

SRCS="$DIR/native/kanti_processing_jni.c $REPO_ROOT/core/native/kanti_lib.c $REPO_ROOT/engine/kt.c $REPO_ROOT/engine/g2p.c"
BASE_FLAGS="-O3 -std=c99 -ffp-contract=off -fno-fast-math -ffile-prefix-map=$REPO_ROOT=. -DKT_WEIGHTS=\"kt_weights.h\" -I$REPO_ROOT/engine -I$REPO_ROOT/core/native -I$JAVA_HOME/include"

if [ -n "$ZIG" ] && [ -x "$ZIG" ]; then
  build_jni() {
    plat="$1"
    target="$2"
    out_name="$3"
    md_inc="$4"
    shared_flags="$5"
    extra_libs="$6"
    mkdir -p "$DIR/library/$plat"
    # shellcheck disable=SC2086
    "$ZIG" cc -target "$target" -s $BASE_FLAGS -I"$md_inc" $shared_flags $SRCS $extra_libs -o "$DIR/library/$plat/$out_name"
  }
  build_jni "macos-aarch64" "aarch64-macos"        "libkanti_processing_jni.dylib" "$JAVA_HOME/include/darwin" "-fPIC -dynamiclib -Wl,-install_name,@rpath/libkanti_processing_jni.dylib" "-lpthread"
  build_jni "macos-x86_64"  "x86_64-macos"         "libkanti_processing_jni.dylib" "$JAVA_HOME/include/darwin" "-fPIC -dynamiclib -Wl,-install_name,@rpath/libkanti_processing_jni.dylib" "-lpthread"
  build_jni "linux-amd64"   "x86_64-linux-gnu.2.28"  "libkanti_processing_jni.so"  "$JAVA_HOME/include/darwin" "-fPIC -shared"     "-lpthread -lm"
  build_jni "linux-aarch64" "aarch64-linux-gnu.2.28" "libkanti_processing_jni.so"  "$JAVA_HOME/include/darwin" "-fPIC -shared"     "-lpthread -lm"
  build_jni "windows-amd64" "x86_64-windows-gnu"   "kanti_processing_jni.dll"      "$REPO_ROOT/core/native/jni_win" "-shared -DKANTI_STATIC" ""
  rm -f "$DIR/library/windows-amd64"/*.pdb "$DIR/library/windows-amd64"/*.lib
  HOST_PLAT="macos-aarch64"
  if [ "$(uname -s)" = "Darwin" ] && [ "$(uname -m)" != "arm64" ]; then HOST_PLAT="macos-x86_64"; fi
  JNI_LIB="$DIR/library/$HOST_PLAT/libkanti_processing_jni.dylib"
else
  UNAME_S="$(uname -s)"
  if [ "$UNAME_S" = "Darwin" ]; then
    JNI_OS="darwin"
    JNI_LIB="$DIR/library/libkanti_processing_jni.dylib"
    SHARED_FLAGS="-dynamiclib"
  else
    JNI_OS="linux"
    JNI_LIB="$DIR/library/libkanti_processing_jni.so"
    SHARED_FLAGS="-shared"
  fi
  # shellcheck disable=SC2086
  cc $BASE_FLAGS -fPIC -I"$JAVA_HOME/include/$JNI_OS" $SHARED_FLAGS $SRCS -lpthread -o "$JNI_LIB"
fi

"$JAVA_HOME/bin/javac" --release 17 -d "$DIR/build/classes" \
  "$DIR"/src/com/kantiai/processing/*.java
"$JAVA_HOME/bin/jar" cf "$DIR/library/kanti-tts.jar" -C "$DIR/build/classes" .

"$JAVA_HOME/bin/javac" --release 17 -cp "$DIR/library/kanti-tts.jar" -d "$DIR/build/test-classes" \
  "$DIR/test/ProofTest.java"

"$JAVA_HOME/bin/java" \
  -cp "$DIR/library/kanti-tts.jar:$DIR/build/test-classes" \
  ProofTest "$REPO_ROOT/test/sentences.txt" "$REPO_ROOT/test/expected.txt"
