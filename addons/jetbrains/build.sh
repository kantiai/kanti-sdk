#!/bin/sh
set -eu

DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
REPO_ROOT="$(CDPATH= cd -- "$DIR/.." && pwd)"
JAVA_HOME="${JAVA_HOME:-/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home}"
KOTLINC="${KOTLINC:-$(command -v kotlinc 2>/dev/null || echo kotlinc)}"
KOTLIN_LIB="${KOTLIN_LIB:-$(CDPATH= cd -- "$(dirname -- "$KOTLINC")/../lib" 2>/dev/null && pwd || echo "")}"

(cd "$REPO_ROOT" && shasum -a 256 -c SHA256SUMS >/dev/null)

mkdir -p "$DIR/build/stubs" "$DIR/build/classes" "$DIR/build/test-classes" "$DIR/build/native" "$DIR/dist"
mkdir -p "$DIR/src/main/resources/META-INF"

# Copy official 40x40 Kanti SVG icon + legal files
cp "$REPO_ROOT/assets/pluginIcon.svg" "$DIR/src/main/resources/META-INF/pluginIcon.svg"
cp "$REPO_ROOT/assets/pluginIcon.svg" "$DIR/src/main/resources/META-INF/pluginIcon_dark.svg"
cp "$REPO_ROOT/LICENSE" "$REPO_ROOT/NOTICE" "$REPO_ROOT/CMUDICT-LICENSE" "$DIR/src/main/resources/META-INF/"

# 1. Compile native JNI library from unmodified C99 engine (all 5 OS/arch targets when Zig is available)
ZIG="${ZIG:-$(command -v zig 2>/dev/null || true)}"
SRCS="$DIR/native/kanti_jni.c $REPO_ROOT/core/native/kanti_lib.c $REPO_ROOT/engine/kt.c $REPO_ROOT/engine/g2p.c"
BASE_FLAGS="-O3 -std=c99 -ffp-contract=off -fno-fast-math -DKT_WEIGHTS=\"kt_weights.h\" -I$REPO_ROOT/engine -I$REPO_ROOT/core/native -I$JAVA_HOME/include"

rm -rf "$DIR/build/native"
mkdir -p "$DIR/build/native"

if [ -n "$ZIG" ] && [ -x "$ZIG" ]; then
  build_jni() {
    plat="$1"
    target="$2"
    out_name="$3"
    md_inc="$4"
    shared_flags="$5"
    extra_libs="$6"
    mkdir -p "$DIR/build/native/$plat"
    # shellcheck disable=SC2086
    "$ZIG" cc -target "$target" $BASE_FLAGS -I"$md_inc" $shared_flags $SRCS $extra_libs -o "$DIR/build/native/$plat/$out_name"
  }
  build_jni "darwin-arm64"   "aarch64-macos"        "libkanti_jni.dylib" "$JAVA_HOME/include/darwin" "-fPIC -dynamiclib" "-lpthread"
  build_jni "darwin-x86_64"  "x86_64-macos"         "libkanti_jni.dylib" "$JAVA_HOME/include/darwin" "-fPIC -dynamiclib" "-lpthread"
  build_jni "linux-x86_64"   "x86_64-linux-gnu.2.28"  "libkanti_jni.so"  "$JAVA_HOME/include/darwin" "-fPIC -shared"     "-lpthread -lm"
  build_jni "linux-aarch64"  "aarch64-linux-gnu.2.28" "libkanti_jni.so"  "$JAVA_HOME/include/darwin" "-fPIC -shared"     "-lpthread -lm"
  build_jni "windows-x86_64" "x86_64-windows-gnu"   "kanti_jni.dll"      "$REPO_ROOT/core/native/jni_win" "-shared -DKANTI_STATIC" ""
  rm -f "$DIR/build/native/windows-x86_64"/*.pdb "$DIR/build/native/windows-x86_64"/*.lib
  HOST_TAG="darwin-arm64"
  if [ "$(uname -s)" = "Darwin" ] && [ "$(uname -m)" != "arm64" ]; then HOST_TAG="darwin-x86_64"; fi
  JNI_LIB="$DIR/build/native/$HOST_TAG/libkanti_jni.dylib"
else
  UNAME_S="$(uname -s)"
  if [ "$UNAME_S" = "Darwin" ]; then
    JNI_OS="darwin"
    JNI_LIB="$DIR/build/native/libkanti_jni.dylib"
    SHARED_FLAGS="-dynamiclib"
  else
    JNI_OS="linux"
    JNI_LIB="$DIR/build/native/libkanti_jni.so"
    SHARED_FLAGS="-shared"
  fi
  # shellcheck disable=SC2086
  cc $BASE_FLAGS -fPIC -I"$JAVA_HOME/include/$JNI_OS" $SHARED_FLAGS $SRCS -lpthread -o "$JNI_LIB"
fi

# 2. Compile compile-only IntelliJ API stubs (avoids 1+ GB IntelliJ SDK download)
"$JAVA_HOME/bin/javac" --release 17 -d "$DIR/build/stubs" \
  $(find "$DIR/api-stubs" -name '*.java')

# 3. Compile Kotlin plugin classes against stubs
JAVA_HOME="$JAVA_HOME" "$KOTLINC" \
  -jvm-target 17 \
  -cp "$DIR/build/stubs" \
  -d "$DIR/build/classes" \
  "$DIR"/src/main/kotlin/com/kantiai/jetbrains/*.kt

# 4. Package plugin JAR and JetBrains Marketplace plugin ZIP
cp -R "$DIR/src/main/resources/META-INF" "$DIR/build/classes/"
"$JAVA_HOME/bin/jar" cf "$DIR/build/kanti-tts-1.0.1.jar" -C "$DIR/build/classes" .

STAGE="$DIR/build/plugin-stage/kanti-tts"
rm -rf "$DIR/build/plugin-stage"
mkdir -p "$STAGE/lib" "$STAGE/native"
cp "$DIR/build/kanti-tts-1.0.1.jar" "$STAGE/lib/"
cp -R "$DIR/build/native/"* "$STAGE/native/"
cp "$REPO_ROOT/LICENSE" "$REPO_ROOT/NOTICE" "$REPO_ROOT/CMUDICT-LICENSE" "$STAGE/"

rm -f "$DIR/dist/kanti-tts-jetbrains-1.0.1.zip"
(cd "$DIR/build/plugin-stage" && zip -rq "$DIR/dist/kanti-tts-jetbrains-1.0.1.zip" kanti-tts)

# 5. Compile and run Kotlin proof test (50/50 reference sentences)
JAVA_HOME="$JAVA_HOME" "$KOTLINC" \
  -jvm-target 17 \
  -cp "$DIR/build/classes:$DIR/build/stubs" \
  -d "$DIR/build/test-classes" \
  "$DIR/test/ProofTest.kt"

"$JAVA_HOME/bin/java" \
  -Dkanti.jni.path="$JNI_LIB" \
  -cp "$DIR/build/test-classes:$DIR/build/classes:$DIR/build/stubs:$KOTLIN_LIB/kotlin-stdlib.jar" \
  com.kantiai.jetbrains.ProofTestKt \
  "$REPO_ROOT/test/sentences.txt" \
  "$REPO_ROOT/test/expected.txt"

ls -lh "$DIR/dist/kanti-tts-jetbrains-1.0.1.zip"
