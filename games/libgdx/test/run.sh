#!/bin/sh
set -eu
java -Djava.io.tmpdir="$PWD/libgdx/build" -cp libgdx/kanti-tts.jar:libgdx/build Proof
javac --release 17 -cp libgdx/kanti-tts.jar -d libgdx/build libgdx/test/Speaker.java
java -Djava.io.tmpdir="$PWD/libgdx/build" -cp libgdx/kanti-tts.jar:libgdx/build Speaker
