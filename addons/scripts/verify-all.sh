#!/bin/sh
# What can run on one computer without the programs. The add-ons with a repository of their own are tested there,
# in the real program, on each change: see the table in README.md.
set -eu
cd "$(dirname -- "$0")/.."

shasum -a 256 -c SHA256SUMS > /dev/null && echo "engine: checksums match"
node core/wasm/test/proof.mjs
make -C core/native test

node vscode/build.js > /dev/null && node vscode/test/proof.js
node browser-extension/build.js > /dev/null && node browser-extension/test/proof.js
node obsidian/build.js > /dev/null && node obsidian/test/proof.js
node stream-deck/build.js > /dev/null && node stream-deck/test/proof.js
node wordpress/build.js > /dev/null && node wordpress/test/proof.js
node google-workspace/build.js > /dev/null && node google-workspace/test/proof.js
node p5js/test/proof.mjs
node coding-assistants/test/proof.mjs
node node-red/test/proof.js
lua neovim/test/proof.lua
./zed/test/proof.sh
./apple-shortcuts/test/proof.sh
python3 jupyter/test/proof.py
sh anki/build.sh > /dev/null && python3 anki/test/proof.py
./processing/build.sh
make -C openframeworks test

max=$(mktemp -d "${TMPDIR:-.}/max.XXXX"); trap 'rm -rf "$max"' EXIT
python3 max-for-live/build.py stream-deck/com.kantiai.kanti-tts.sdPlugin/wasm/kanti.wasm "$max" && node max-for-live/test/proof.js "$max/javascript/kanti.say.js"

echo "PASS: every add-on above gives the same 50 sentences, sample for sample."
