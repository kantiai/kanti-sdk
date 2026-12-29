#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [ -f ../engine/package.sh ]; then
    cd ..
    engine/package.sh zephyr
    cd dist/zephyr
fi
d=$(mktemp -d "${TMPDIR:?}/zephyr.XXXXXXXX")
trap 'rm -rf "$d"' EXIT
cmake -S test -B "$d"
cmake --build "$d" -j1
"$d/check"
