#!/bin/sh
# Package the NVDA add-on (.nvda-addon zip archive) with licence notices.
set -eu

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
OUT="${1:-$SCRIPT_DIR/kantiTiny-1.0.0.nvda-addon}"
STAGE="$SCRIPT_DIR/.stage"

rm -rf "$STAGE" "$OUT"
mkdir -p "$STAGE/synthDrivers/lib/x64" "$STAGE/synthDrivers/lib/x86" "$STAGE/doc/en"
cp "$SCRIPT_DIR/manifest.ini" "$STAGE/"
cp "$SCRIPT_DIR/doc/en/readme.html" "$STAGE/doc/en/"
cp "$SCRIPT_DIR/addon/synthDrivers/kanti_tiny.py" "$STAGE/synthDrivers/"
cp "$REPO_ROOT/LICENSE" "$REPO_ROOT/NOTICE" "$REPO_ROOT/CMUDICT-LICENSE" "$STAGE/"

if [ -f "$REPO_ROOT/c/dist/windows-x86_64/kanti.dll" ]; then
    cp "$REPO_ROOT/c/dist/windows-x86_64/kanti.dll" "$STAGE/synthDrivers/lib/x64/"
fi
if [ -f "$REPO_ROOT/c/dist/windows-x86/kanti.dll" ]; then
    cp "$REPO_ROOT/c/dist/windows-x86/kanti.dll" "$STAGE/synthDrivers/lib/x86/"
fi

(cd "$STAGE" && python3 -c "
import os, sys, zipfile
out = sys.argv[1]
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as zf:
    for root, _, files in os.walk('.'):
        for fn in sorted(files):
            p = os.path.join(root, fn)
            zf.write(p, os.path.relpath(p, '.'))
" "$OUT")
rm -rf "$STAGE"
ls -lh "$OUT"
