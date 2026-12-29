#!/bin/sh
set -eu

DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
REPO_ROOT="$(CDPATH= cd -- "$DIR/../.." && pwd)"
NOTIFY="$REPO_ROOT/shell/kanti-notify"

# Verify dry-run message formatting
MSG1="$("$NOTIFY" --dry-run --cmd "cargo_test" --status 0 --duration 14)"
[ "$MSG1" = "cargo test finished in 14 seconds." ]
MSG2="$("$NOTIFY" --dry-run --cmd "pytest" --status 2 --duration 65)"
[ "$MSG2" = "pytest failed with exit code 2 after 1 minute 5 seconds." ]

# Verify empty text rejection
if "$NOTIFY" --dry-run "   " >/dev/null 2>&1; then
  echo "Expected empty text failure" >&2
  exit 1
fi

# Verify zsh & bash hook syntax
zsh -n "$REPO_ROOT/shell/zsh/kanti-notify.zsh"
bash -n "$REPO_ROOT/shell/bash/kanti-notify.bash"

# Verify 50/50 reference sentences
OUT="${TMPDIR:-/tmp}/shell_got.txt"
"$NOTIFY" --lines "$REPO_ROOT/test/sentences.txt" > "$OUT"
cmp "$OUT" "$REPO_ROOT/test/expected.txt"
echo "PASS shell: 50 of 50 sentences match, sample for sample"
