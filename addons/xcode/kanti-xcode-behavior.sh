#!/bin/sh
set -eu

# Xcode Behavior script for Kanti Tiny.
# Attach in Xcode > Settings > Behaviors > Build Succeeds / Fails / Testing Succeeds / Fails > Run.

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
NOTIFY="${KANTI_NOTIFY:-$SCRIPT_DIR/../shell/kanti-notify}"
EVENT="${1:-build-done}"
PROJECT_NAME="${XcodeProject:-Project}"
PROJECT_NAME="$(printf "%s" "$PROJECT_NAME" | sed 's/\.xcodeproj$//;s/\.xcworkspace$//;s/[_-]/ /g')"
ALERT_MSG="${XcodeAlertMessage:-}"

case "$EVENT" in
  build-succeeds)
    MSG="$PROJECT_NAME build succeeded."
    ;;
  build-fails)
    MSG="$PROJECT_NAME build failed."
    if [ -n "$ALERT_MSG" ]; then MSG="$MSG $ALERT_MSG"; fi
    ;;
  testing-succeeds)
    MSG="$PROJECT_NAME tests passed."
    ;;
  testing-fails)
    MSG="$PROJECT_NAME tests failed."
    if [ -n "$ALERT_MSG" ]; then MSG="$MSG $ALERT_MSG"; fi
    ;;
  *)
    MSG="${ALERT_MSG:-$PROJECT_NAME finished.}"
    ;;
esac

if [ "${KANTI_DRY_RUN:-0}" = "1" ]; then
  printf "%s\n" "$MSG"
  exit 0
fi

exec "$NOTIFY" "$MSG"
