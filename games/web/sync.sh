#!/bin/sh
set -eu
cd "$(dirname "$0")"
src=${1:-../../npm}
mkdir -p npm
for f in index.js node.js play.js runtime.js element.js element.d.ts core.js cli.js voice.js index.d.ts browser.d.ts package.json LICENSE NOTICE CMUDICT-LICENSE; do cp "$src/$f" npm/; done
shasum -a 256 npm/* > SHA256SUMS
