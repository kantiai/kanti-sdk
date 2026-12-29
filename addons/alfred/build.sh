#!/bin/sh
set -eu
DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
REPO_ROOT="$(CDPATH= cd -- "$DIR/.." && pwd)"

plutil -lint "$DIR/info.plist"
STAGE="$DIR/build/stage"
rm -rf "$STAGE"
mkdir -p "$STAGE" "$DIR/dist"

cp "$DIR/info.plist" "$DIR/speak.sh" "$STAGE/"
chmod +x "$STAGE/speak.sh"
ARM_CLI="$REPO_ROOT/core/native/build/cross/darwin-arm64/kanti-tts"
X64_CLI="$REPO_ROOT/core/native/build/cross/darwin-x86_64/kanti-tts"
if [ -f "$ARM_CLI" ] && [ -f "$X64_CLI" ] && command -v lipo >/dev/null 2>&1; then
  lipo -create "$ARM_CLI" "$X64_CLI" -output "$STAGE/kanti-tts"
else
  cp "$REPO_ROOT/core/native/build/kanti-tts" "$STAGE/kanti-tts"
fi
chmod +x "$STAGE/kanti-tts"
cp "$REPO_ROOT/assets/icons/icon-256.png" "$STAGE/icon.png"
cp "$REPO_ROOT/LICENSE" "$REPO_ROOT/NOTICE" "$REPO_ROOT/CMUDICT-LICENSE" "$STAGE/"

rm -f "$DIR/dist/kanti-tts.alfredworkflow"
(cd "$STAGE" && zip -rq "$DIR/dist/kanti-tts.alfredworkflow" .)
ls -lh "$DIR/dist/kanti-tts.alfredworkflow"
