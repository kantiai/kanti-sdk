#!/bin/sh
DIR="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
echo "Shortcut completed offline." | "$DIR/kanti-shortcut.sh" --wav-path "$DIR/example/shortcut-demo.wav"
