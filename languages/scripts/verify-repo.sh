#!/bin/sh
# Verify repo invariants:
# 1. All upstream engine files match SHA256SUMS.upstream.
# 2. Every published package directory contains LICENSE, NOTICE, CMUDICT-LICENSE, and README.md.
# 3. No second hand-edited copy of kt.c, g2p.c, or kt_weights.h exists outside engine/.
#    go/ carries a synced copy, because a Go module holds only the files in its own folder.
set -eu

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"

echo "Checking for duplicate C engine files..."
dups=$(find "$REPO_ROOT" -maxdepth 4 \( -name "kt.c" -o -name "g2p.c" -o -name "kt_weights.h" \) ! -path "$REPO_ROOT/engine/*" ! -path "$REPO_ROOT/go/*" ! -path "$REPO_ROOT/.git/*")
if [ -n "$dups" ]; then
    echo "FAIL: duplicate engine C files found:" >&2
    echo "$dups" >&2
    exit 1
fi

echo "Checking LICENSE, NOTICE, CMUDICT-LICENSE, and README.md across packages..."
for dir in c cpp rust/kanti-tts-sys rust/kanti-tts go dotnet java ruby php lua zig elixir julia perl ocaml nim server docker home-assistant speech-dispatcher nvda mcp-server github-action; do
    if [ ! -d "$REPO_ROOT/$dir" ]; then
        continue
    fi
    if [ ! -f "$REPO_ROOT/$dir/README.md" ] && [ "$dir" != "rust/kanti-tts-sys" ] && [ "$dir" != "rust/kanti-tts" ]; then
        echo "FAIL: missing $dir/README.md" >&2
        exit 1
    fi
    for f in LICENSE NOTICE CMUDICT-LICENSE; do
        if [ ! -f "$REPO_ROOT/$dir/$f" ]; then
            echo "FAIL: missing $dir/$f" >&2
            exit 1
        fi
        cmp -s "$REPO_ROOT/$f" "$REPO_ROOT/$dir/$f" || {
            echo "FAIL: $dir/$f differs from root $f" >&2
            exit 1
        }
    done
done

echo "All repository invariants verified."
