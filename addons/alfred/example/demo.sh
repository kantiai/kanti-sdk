#!/bin/sh
DIR="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
"$DIR/../core/native/build/kanti-tts" "Alfred workflow ready." "$DIR/example/alfred-demo.wav"
echo "Wrote $DIR/example/alfred-demo.wav"
