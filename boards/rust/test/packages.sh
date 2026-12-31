#!/bin/bash
# Makes both .crate files, builds from them and checks that the licences are inside.
set -euo pipefail
cd "$(dirname "$0")/../.."
rust/package.sh
cd dist/rust
cargo package --workspace --allow-dirty -j1
for file in "${CARGO_TARGET_DIR:-target}"/package/kanti-tts-embedded*.crate; do
  wc -c "$file"
  for legal in LICENSE NOTICE CMUDICT-LICENSE; do
    tar -xOf "$file" "$(basename "$file" .crate)/$legal" | cmp - "../../$legal"
  done
done
