#!/bin/sh
# Xcode runs this when a build or a test run is over. $1 is what to say about the project.
HERE="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
[ -z "${KANTI_XCODE_ENV:-}" ] || env > "$KANTI_XCODE_ENV"
NAME="${XcodeProject:-${XcodeWorkspace:-}}"
NAME="$(basename "${NAME:-Your project}" | sed 's/\.xcodeproj$//; s/\.xcworkspace$//; s/\.playground$//; s/[_-]/ /g; s/\([a-z]\)\([A-Z]\)/\1 \2/g')"
exec "$HERE/say" "$NAME $1"
