#!/bin/sh
# Tells Xcode to say how a build or a test run went. Your other behaviors stay as they are.
#   sh install.sh              build fails, tests pass, tests fail
#   sh install.sh --all        build succeeds too
#   sh install.sh --remove
set -eu
HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
EVENTS="BuildFails TestingSucceeds TestingFails"
case "${1:-}" in
  "") ;;
  --all) EVENTS="BuildSucceeds $EVENTS" ;;
  --remove) EVENTS="BuildSucceeds $EVENTS" ;;
  *) sed -n '2,5p' "$0"; exit 2 ;;
esac
if pgrep -xq Xcode; then echo "Please quit Xcode first: it writes its settings when it quits." >&2; exit 1; fi

PLIST="$(mktemp "${TMPDIR:-/tmp}/xcode.XXXXXX")"
trap 'rm -f "$PLIST"' EXIT
defaults export com.apple.dt.Xcode - > "$PLIST" 2>/dev/null || plutil -create xml1 "$PLIST"
[ -s "$PLIST" ] || plutil -create xml1 "$PLIST"
pb() { /usr/libexec/PlistBuddy -c "$1" "$PLIST" >/dev/null 2>&1; }
for key in Xcode.AlertEvents Xcode.AlertEvents.4_1; do
  for event in $EVENTS; do
    at=":$key:Xcode.AlertEvent.$event:Xcode.Alert.RunScript"
    script="$HERE/events/$event"
    old="$(/usr/libexec/PlistBuddy -c "Print $at:path" "$PLIST" 2>/dev/null || true)"
    if [ "${1:-}" = --remove ]; then
      case "$old" in "$HERE"/*) pb "Set $at:enabled false"; pb "Set $at:path ''" ;; esac
      continue
    fi
    case "$old" in
      ""|"$HERE"/*) ;;
      *) [ "$(/usr/libexec/PlistBuddy -c "Print $at:enabled" "$PLIST" 2>/dev/null || echo false)" = false ] || {
           echo "$event already runs $old. It stays. To have both, call $script from it."; continue; } ;;
    esac
    pb "Delete $at" || true
    pb "Add $at:enabled bool true"
    pb "Add $at:path string $script"
  done
done
defaults import com.apple.dt.Xcode "$PLIST"
if [ "${1:-}" = --remove ]; then echo "Removed. Xcode is quiet again."; else
  "$HERE/say" "Xcode will tell you." || true
  echo "Done. Open Xcode and build. To change it: Xcode > Settings > Behaviors."
fi
