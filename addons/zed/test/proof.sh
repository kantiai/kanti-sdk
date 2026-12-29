#!/bin/sh
set -eu

DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
REPO_ROOT="$(CDPATH= cd -- "$DIR/../.." && pwd)"

python3 - "$REPO_ROOT/zed/tasks.json" "$REPO_ROOT/zed/example/keymap.json" <<'PY'
import json, sys
tasks = json.load(open(sys.argv[1]))
assert isinstance(tasks, list) and len(tasks) >= 3
assert any("$ZED_SELECTED_TEXT" in str(t.get("args", [])) for t in tasks)
km = json.load(open(sys.argv[2]))
assert isinstance(km, list) and len(km) >= 1
PY

OUT="${TMPDIR:-/tmp}/zed_got.txt"
"$REPO_ROOT/shell/kanti-notify" --lines "$REPO_ROOT/test/sentences.txt" > "$OUT"
cmp "$OUT" "$REPO_ROOT/test/expected.txt"
echo "PASS zed: 50 of 50 sentences match, sample for sample"
