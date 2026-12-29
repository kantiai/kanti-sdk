#!/bin/sh
# Example: wrap a build/test command with kanti-notify
DIR="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
"$DIR/kanti-notify" --wav "$DIR/example/demo.wav" "Tests passed in 12 seconds."
echo "Wrote $DIR/example/demo.wav"
