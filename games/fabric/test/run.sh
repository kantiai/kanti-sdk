#!/bin/sh
set -eu
java -Djava.io.tmpdir="$PWD/fabric/build" -cp fabric/kanti-tts.jar:fabric/build Proof
