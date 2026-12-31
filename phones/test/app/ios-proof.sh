#!/usr/bin/env bash
# Installs an app in a booted iPhone simulator and waits for its 50 sentence result.
# Use: ios-proof.sh App.app app.id
set -euo pipefail
device="$(xcrun simctl list devices available -j | python3 -c 'import json,sys; print(next(d["udid"] for r in json.load(sys.stdin)["devices"].items() if "iOS" in r[0] for d in r[1] if "iPhone" in d["name"]))')"
xcrun simctl boot "$device" || true
xcrun simctl bootstatus "$device"
xcrun simctl install "$device" "$1"
log="$(mktemp)"
xcrun simctl spawn "$device" log stream --style compact --predicate 'eventMessage CONTAINS "KANTI"' >"$log" 2>&1 &
sleep 5
# A terminal of its own, because Capacitor prints to stdout and a plain file would get the lines late or never.
xcrun simctl launch --console-pty "$device" "$2" >"$log.out" 2>&1 </dev/null &
trap 'kill $(jobs -p) 2>/dev/null' EXIT
line=""
for _ in $(seq 120); do
  sleep 5
  line="$(cat "$log" "$log.out" 2>/dev/null | grep -o 'KANTI-PROOF.*' | tail -1 || true)"
  [[ -n "$line" ]] && break
done
cat "$log" "$log.out" | grep KANTI | tail -40 || tail -40 "$log.out"
[[ "$line" == "KANTI-PROOF 50 of 50"* ]]
