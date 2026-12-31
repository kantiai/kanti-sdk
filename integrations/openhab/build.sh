#!/bin/sh
# Builds and checks the openHAB add-on: sh build.sh NATIVES_FOLDER
# NATIVES_FOLDER is the artifact "libkanti-jni" of the workflow natives.yml. Needs curl and a JDK 21 or newer.
set -eu
natives=$(cd "${1:?usage: build.sh NATIVES_FOLDER}" && pwd)
cd "$(dirname "$0")"
release=https://openhab.jfrog.io/artifactory/libs-release
rm -rf build
mkdir -p build/classes/META-INF build/classes/natives build/test libs

get() { # ADDRESS SHA256
  file=libs/${1##*/}
  test -s "$file" || { curl -fsSL --retry 5 -o "$file.part" "$1"; mv "$file.part" "$file"; }
  python3 -c 'import hashlib, sys; sys.exit(hashlib.sha256(open(sys.argv[1], "rb").read()).hexdigest() != sys.argv[2])' \
    "$file" "$2" || { echo "$file is not the expected file" >&2; exit 1; }
}
get $release/org/openhab/core/bundles/org.openhab.core/5.3.0/org.openhab.core-5.3.0.jar \
  296629d598172d8c1f8afd25de69fe35bb23bab3d6139d971fce83fa4cf62802
get $release/org/openhab/core/bundles/org.openhab.core.audio/5.3.0/org.openhab.core.audio-5.3.0.jar \
  1ea0823857d9e5f6b0d8c2f171503f99c88f154a1a2112750d464f16c144300c
get $release/org/openhab/core/bundles/org.openhab.core.voice/5.3.0/org.openhab.core.voice-5.3.0.jar \
  b6558027fe13388bec473f516780765985dbd9bc63ea932b5d78f8582689aa58

api=$(ls libs/org.openhab.*.jar | tr '\n' ':')
javac --release 21 -d build/classes -cp "$api" $(find src ../../languages/java/src/main/java -name '*.java')
for folder in linux-x64 linux-arm64 linux-musl-x64 linux-musl-arm64 osx-x64 osx-arm64 win-x64 win-arm64; do
  cp -R "$natives/$folder" build/classes/natives/
done
cp LICENSE NOTICE CMUDICT-LICENSE build/classes/META-INF/
cp -R bundle/. build/classes/
jar=build/com.kantiai.openhab.voice.kantitts-1.0.0.jar
jar cfm "$jar" manifest.txt -C build/classes .

javac --release 21 -d build/test -cp "$jar:$api" test/Proof.java
java -cp "$jar:build/test:$api" com.kantiai.openhab.internal.Proof test
ls -l "$jar"
