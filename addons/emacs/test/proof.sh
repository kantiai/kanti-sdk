#!/bin/sh
set -eu

DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
REPO_ROOT="$(CDPATH= cd -- "$DIR/../.." && pwd)"
CLI="$REPO_ROOT/core/native/build/kanti-tts"

# Verify balanced parens and basic Elisp syntax via Python
python3 - "$REPO_ROOT/emacs/kanti-tts.el" <<'PY'
import sys
src = open(sys.argv[1], "r", encoding="utf-8").read()
assert "(provide 'kanti-tts)" in src
assert "kanti-read-region" in src
assert "kanti-read-error" in src
assert "kanti-compilation-notify-mode" in src
# Verify parentheses balance outside strings/comments
depth = 0
in_str = False
esc = False
i = 0
n = len(src)
while i < n:
    ch = src[i]
    if in_str:
        if esc:
            esc = False
        elif ch == "\\":
            esc = True
        elif ch == '"':
            in_str = False
    else:
        if ch == ";":
            while i < n and src[i] != "\n":
                i += 1
            continue
        elif ch == "?":
            i += 2
            continue
        elif ch == '"':
            in_str = True
        elif ch == "(":
            depth += 1
        elif ch == ")":
            depth -= 1
            assert depth >= 0, "Unmatched )"
    i += 1
assert depth == 0, f"Unbalanced parens: depth={depth}"
PY

# Verify 50/50 sentences through kanti-tts backend
OUT="$(mktemp "${TMPDIR:-/tmp}/emacs_got.XXXXXX")"
trap 'rm -f "$OUT"' EXIT
"$CLI" --lines "$REPO_ROOT/test/sentences.txt" > "$OUT"
cmp "$OUT" "$REPO_ROOT/test/expected.txt"
echo "PASS emacs: 50 of 50 sentences match, sample for sample"
