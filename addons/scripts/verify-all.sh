#!/bin/sh
set -eu

REPO_ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
cd "$REPO_ROOT"

echo "1. Verifying engine SHA256SUMS..."
shasum -a 256 -c SHA256SUMS >/dev/null

echo "2. Verifying core WASM and native runtimes..."
node core/wasm/test/proof.mjs
make -C core/native test

echo "3. Verifying IDE and editor integrations..."
node vscode/test/proof.js
./jetbrains/build.sh
lua neovim/test/proof.lua
./emacs/test/proof.sh
python3 sublime/test/proof.py
python3 jupyter/test/proof.py
./shell/test/proof.sh
node coding-assistants/test/proof.mjs
./zed/test/proof.sh
./xcode/test/proof.sh

echo "4. Verifying creative tool integrations..."
blender --background --factory-startup --python-exit-code 1 --python blender/test/proof_blender.py
python3 davinci-resolve/test/proof.py
python3 audacity/test/proof.py
lua reaper/test/proof.lua
lua obs/test/proof.lua
node max-for-live/test/proof.js
./processing/build.sh
node p5js/test/proof.mjs
make -C openframeworks test
python3 touchdesigner/test/proof.py

echo "5. Verifying everyday app integrations..."
node browser-extension/test/proof.js
node obsidian/test/proof.js
node raycast/test/proof.js
./alfred/test/proof.sh
./apple-shortcuts/test/proof.sh
python3 autohotkey/test/proof.py
node stream-deck/test/proof.js
node n8n/test/proof.js
node node-red/test/proof.js
python3 libreoffice/test/proof.py
node google-workspace/test/proof.js
node wordpress/test/proof.js
python3 anki/test/proof.py
python3 calibre/test/proof.py

echo "ALL 34 PLATFORMS VERIFIED: 50 of 50 sentences match sample for sample."
