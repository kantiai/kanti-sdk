#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
"${GODOT:-godot}" --headless --import
"${GODOT:-godot}" --headless --quit-after 20000 --script test/proof.gd
