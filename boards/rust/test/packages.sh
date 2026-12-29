#!/bin/bash
# Validate both archives before either crate exists on crates.io.
set -euo pipefail
cd "$(dirname "$0")/../.."
rust/package.sh
cd dist/rust
d=$(mktemp -d "${TMPDIR:?}/cargo-source.XXXXXXXX")
trap 'rm -rf "$d"' EXIT
cargo package --offline -p kanti-tts-embedded-sys --allow-dirty -j1
python3 - "$d" <<'PY'
import hashlib, json, shutil, sys
from pathlib import Path
src = Path("target/package/kanti-tts-embedded-sys-1.0.0")
local = Path(sys.argv[1]) / src.name
shutil.copytree(src, local)
def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()
files = {str(p.relative_to(local)): digest(p) for p in local.rglob("*") if p.is_file()}
metadata = {"files": files, "package": digest(Path(str(src)+".crate"))}
(local/".cargo-checksum.json").write_text(json.dumps(metadata))
PY
cargo package --offline -p kanti-tts-embedded --allow-dirty -j1 \
  --config 'source.crates-io.replace-with="local"' --config "source.local.directory='$d'"
for file in target/package/*.crate; do
  wc -c "$file"
  for legal in LICENSE NOTICE CMUDICT-LICENSE; do
    tar -xOf "$file" "$(basename "$file" .crate)/$legal" | cmp - "../../$legal"
  done
done
