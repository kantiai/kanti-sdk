#!/usr/bin/env bash
# Installs an app on the running Android emulator and waits for its 50 sentence result.
# Use: android-proof.sh app.apk app.id
set -euo pipefail
adb install -r "$1"
adb logcat -c
adb shell monkey -p "$2" -c android.intent.category.LAUNCHER 1 >/dev/null
for _ in $(seq 60); do
  sleep 5
  line="$(adb logcat -d | grep -o 'KANTI-PROOF.*' | tail -1 || true)"
  [[ -n "$line" ]] && break
done
adb logcat -d | grep -E 'KANTI|FATAL|AndroidRuntime' | tail -40 || true
[[ "$line" == "KANTI-PROOF 50 of 50"* ]]
