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
xcrun simctl launch --stdout="$log.out" --stderr="$log.err" "$device" "$2"
for _ in $(seq 60); do
  sleep 5
  line="$(cat "$log" "$log.out" "$log.err" 2>/dev/null | grep -o 'KANTI-PROOF.*' | tail -1 || true)"
  [[ -n "$line" ]] && break
done
cat "$log" "$log.out" "$log.err" | grep KANTI | tail -40 || true
[[ "$line" == "KANTI-PROOF 50 of 50"* ]]
