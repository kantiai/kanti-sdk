#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
engine/package.sh "$1"
KANTI_SRC="$PWD/dist/$1/src" test/run.sh
