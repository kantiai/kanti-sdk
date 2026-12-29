#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
editor=${UNITY:-$(command -v Unity || true)}
if [ -z "$editor" ] || [ ! -x "$editor" ]; then
  echo "error: Unity editor not found; put Unity on PATH or set UNITY=/path/to/Unity" >&2
  exit 1
fi
unset XDG_DATA_HOME XDG_CONFIG_HOME XDG_CACHE_HOME
p=$(mktemp -d "$PWD/../KantiProof.XXXXXX")
trap 'rm -rf "$p/Library"' EXIT
mkdir -p "$p"/{Assets/Tests,Assets/Editor,Packages,ProjectSettings}
echo 'm_EditorVersion: 6000.3.29f1' >"$p/ProjectSettings/ProjectVersion.txt"
echo '{"dependencies":{"com.unity.modules.audio":"1.0.0","com.unity.modules.physics":"1.0.0","com.unity.test-framework":"1.6.0"}}' >"$p/Packages/manifest.json"
cp -R unity/Assets/KantiTiny "$p/Assets/"
cp unity/test/{VoiceTests.cs,Tests.asmdef} test/*.txt "$p/Assets/Tests/"
cp unity/example/Export.cs "$p/Assets/Editor/"
export KANTI_EXPORT="$p/kanti-tts.unitypackage"
export UPM_CACHE_ROOT="$p/Cache"
run_editor() {
  if pgrep -x Unity >/dev/null; then echo "Unity already running"; exit 1; fi
  "$editor" -batchmode -nographics -projectPath "$p" -job-worker-count 1 -logFile "$p/$1.log" "${@:2}" || { grep -Ei 'error CS|failed to load|compilation failed|aborting|No valid Unity Editor license' "$p/$1.log" | tail -20; return 1; }
}
run_editor test -runTests -testPlatform EditMode -testResults "$p/results.xml" -testFilter VoiceTests
python3 - "$p/results.xml" <<'PY'
import sys,xml.etree.ElementTree as ET
r=ET.parse(sys.argv[1]).getroot()
print({k:r.get(k) for k in ('result','total','passed','failed','skipped')})
assert r.get('failed')=='0' and r.get('passed')=='53'
PY
run_editor export -quit -executeMethod Export.Run
test -s "$KANTI_EXPORT"
cp -R "$p/Assets/KantiTiny" unity/Assets/
cp "$p/Assets/KantiTiny.meta" unity/Assets/
tar tzf "$KANTI_EXPORT" | wc -l
cp "$KANTI_EXPORT" unity/kanti-tts.unitypackage
python3 unity/archive.py --upm-only
du -sh "$p"
