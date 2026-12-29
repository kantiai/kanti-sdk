#!/bin/sh
# Stage verified C sources into elixir/c_src/vendor/ right before `mix hex.build` or `mix hex.publish`.
# Run `./elixir/prepare-publish.sh clean` afterward so git keeps a single C source of truth.
set -eu

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
TARGET="$SCRIPT_DIR/c_src/vendor"

if [ "${1:-}" = "clean" ]; then
    rm -rf "$TARGET"
    echo "Cleaned $TARGET"
    exit 0
fi

rm -rf "$TARGET"
mkdir -p "$TARGET"
cp "$REPO_ROOT/c/include/kanti.h" "$REPO_ROOT/c/src/kanti_lib.c" \
   "$REPO_ROOT/engine/"*.c "$REPO_ROOT/engine/"*.h "$REPO_ROOT/engine/"*.inc "$TARGET/"
echo "Staged C sources into $TARGET"
