#!/bin/sh
# Stage verified engine/ C sources into kanti-tts-sys/engine/ right before `cargo package` or `cargo publish`.
# Run `./rust/prepare-publish.sh clean` afterward so git keeps a single C source of truth.
set -eu

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
TARGET="$SCRIPT_DIR/kanti-tts-sys/engine"

if [ "${1:-}" = "clean" ]; then
    rm -rf "$TARGET"
    echo "Cleaned $TARGET"
    exit 0
fi

rm -rf "$TARGET"
mkdir -p "$TARGET"
cp "$REPO_ROOT/engine/"*.c "$REPO_ROOT/engine/"*.h "$REPO_ROOT/engine/"*.inc "$TARGET/"
echo "Staged engine C sources into $TARGET"
