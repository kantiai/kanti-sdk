#!/bin/sh
# JARS is a folder with kanti-tts-java, gdx, gdx-platform natives, the headless and lwjgl3 backends,
# gdx-jnigen-loader, jlayer, jorbis, lwjgl and lwjgl-openal with their natives.
set -eu
cd "$(dirname "$0")/.."
data=test; [ -f test/sentences.txt ] || data=../test
rm -rf build && mkdir -p build/classes build/test
java=${JAVA_HOME:+$JAVA_HOME/bin/}
"${java}javac" --release 8 -Xlint:-options -cp "$JARS/*" -d build/classes src/main/java/com/kantiai/gdx/*.java
"${java}javac" --release 8 -Xlint:-options -cp "$JARS/*:build/classes" -d build/test test/Check.java example/Captain.java
ALSOFT_DRIVERS=null "${java}java" -Ddata=$data -cp "$JARS/*:build/classes:build/test" Check
