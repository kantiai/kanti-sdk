#!/bin/sh
set -eu

REPO_ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
SITE_SRC="${1:-${KANTI_SITE_SRC:-}}"
if [ -z "$SITE_SRC" ]; then
  echo "usage: assets/sync-icons.sh /path/to/site-assets (or set KANTI_SITE_SRC)" >&2
  exit 1
fi

mkdir -p "$REPO_ROOT/assets/icons"

cp "$SITE_SRC/mark.svg" "$REPO_ROOT/assets/mark.svg"
cp "$SITE_SRC/icon-512.png" "$REPO_ROOT/assets/icons/icon-512.png"
cp "$SITE_SRC/icon-192.png" "$REPO_ROOT/assets/icons/icon-192.png"
cp "$SITE_SRC/favicon-32x32.png" "$REPO_ROOT/assets/icons/icon-32.png"
cp "$SITE_SRC/favicon-16x16.png" "$REPO_ROOT/assets/icons/icon-16.png"

# Generate standard marketplace icon PNG sizes strictly from the official icon-512.png
python3 - "$REPO_ROOT/assets/icons" <<'PY'
import os, sys
from PIL import Image

out_dir = sys.argv[1]
src = Image.open(os.path.join(out_dir, "icon-512.png")).convert("RGBA")
for size in (24, 40, 48, 64, 72, 90, 96, 128, 144, 256, 288, 300):
    resized = src.resize((size, size), Image.Resampling.LANCZOS)
    resized.save(os.path.join(out_dir, f"icon-{size}.png"), format="PNG", optimize=True)

# Chrome Web Store 128x128 icon with 96x96 artwork + 16px transparent padding
cws = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
cws.paste(src.resize((96, 96), Image.Resampling.LANCZOS), (16, 16))
cws.save(os.path.join(out_dir, "icon-128-cws.png"), format="PNG", optimize=True)
PY

# JetBrains pluginIcon.svg requires 40x40 SVG with 2px transparent padding (5% each side), keeping exact official mark paths
python3 - "$REPO_ROOT/assets/mark.svg" "$REPO_ROOT/assets/pluginIcon.svg" <<'PY'
import sys, re
svg = open(sys.argv[1], "r", encoding="utf-8").read()
inner = re.sub(r'^<svg[^>]*>\s*', '', svg.strip())
inner = re.sub(r'\s*</svg>$', '', inner)
out = (
    '<svg xmlns="http://www.w3.org/2000/svg" width="40" height="40" viewBox="0 0 1024 1024" role="img" aria-label="Kanti AI">\n'
    '  <g transform="translate(51.2, 51.2) scale(0.9)">\n'
    + inner + '\n'
    '  </g>\n'
    '</svg>\n'
)
open(sys.argv[2], "w", encoding="utf-8").write(out)
PY

echo "Synced official Kanti mark and generated standard PNG sizes in assets/icons/"
