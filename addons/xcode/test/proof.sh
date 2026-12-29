#!/bin/sh
set -eu

DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
REPO_ROOT="$(CDPATH= cd -- "$DIR/../.." && pwd)"

MSG1="$(KANTI_DRY_RUN=1 XcodeProject="MyApp.xcodeproj" "$REPO_ROOT/xcode/kanti-xcode-behavior.sh" build-succeeds)"
[ "$MSG1" = "MyApp build succeeded." ]
MSG2="$(KANTI_DRY_RUN=1 XcodeProject="MyApp.xcodeproj" XcodeAlertMessage="2 errors" "$REPO_ROOT/xcode/kanti-xcode-behavior.sh" build-fails)"
[ "$MSG2" = "MyApp build failed. 2 errors" ]

OUT="${TMPDIR:-/tmp}/xcode_got.txt"
"$REPO_ROOT/shell/kanti-notify" --lines "$REPO_ROOT/test/sentences.txt" > "$OUT"
cmp "$OUT" "$REPO_ROOT/test/expected.txt"
echo "PASS xcode: 50 of 50 sentences match, sample for sample"
