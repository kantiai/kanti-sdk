#!/bin/sh
# The real Xcode builds and tests a small project. The behaviors write what they say to a file.
set -eu
R="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"; W="$(mktemp -d)"
cp -R "$R/test/Coffee" "$W/"; cd "$W/Coffee"; xcodegen -q
i=0
while IFS= read -r line; do i=$((i + 1)); "$R/bin/darwin-$(uname -m)/kanti-tts" "$line" "$W/a.wav"; tail -c +45 "$W/a.wav" > "$W/a.pcm"; echo "$i $(python3 "$R/test/fnv.py" "$W/a.pcm")"; done < "$R/test/sentences.txt" > "$W/got.txt"
cmp "$W/got.txt" "$R/test/expected.txt"; echo "50 of 50 sentences match, sample for sample"
# A behavior the person made before must stay.
defaults write com.apple.dt.Xcode Xcode.AlertEvents -dict Xcode.AlertEvent.BuildStart '{"Xcode.Alert.RunScript"={enabled=1;path="/usr/bin/true";};}'
KANTI_SAY_FILE="$W/said" sh "$R/install.sh" --all
defaults read com.apple.dt.Xcode Xcode.AlertEvents
[ "$(defaults read com.apple.dt.Xcode Xcode.AlertEvents | grep -c /usr/bin/true)" = 1 ]
launchctl setenv KANTI_SAY_FILE "$W/said"; launchctl setenv KANTI_XCODE_ENV "$W/env"; : > "$W/said"
APP="$(cd "$(xcode-select -p)/../.." && pwd -P)"; echo "$APP"
# A Mac that never opened Xcode asks first which platforms to load. These are the answers a person gives there.
for sdk in macosx iphoneos watchos appletvos xros; do
  b="$(xcrun --sdk $sdk --show-sdk-build-version 2>/dev/null || true)"
  defaults write com.apple.dt.Xcode "IDEPlatformsFirstLaunchPresentedSDKVersions-$sdk" -array "$b"
  [ $sdk = macosx ] || defaults write com.apple.dt.Xcode "IDEPlatformsFirstLaunchSelected-$sdk" -bool false
done
defaults write com.apple.dt.Xcode IDELanguageModelSelectedDuringFirstLaunch -bool false
defaults write com.apple.dt.Xcode IDEAllowWhatsNewWindow -bool false
go() { osascript -l JavaScript "$R/test/xcode.js" "$APP" "$PWD/CoffeeApp.xcodeproj" "$1"; sleep 3; echo "said:"; cat "$W/said"; }
go build; tail -1 "$W/said" | grep -qx "Coffee App is built."
go test; tail -1 "$W/said" | grep -qx "Coffee App passed its tests."
sed -i '' 's/cups(3), 4/cups(3), 5/' Tests/CoffeeTests.swift; sleep 3
go test; tail -1 "$W/said" | grep -qx "Coffee App failed its tests."; open -a "$APP" Tests/CoffeeTests.swift; sleep 5; screencapture -x "$R/xcode.png" || true
echo 'let broken: Int = "tea"' >> App/Coffee.swift; sleep 3
go build; tail -1 "$W/said" | grep -qx "Coffee App does not build."
grep -i "^Xcode" "$W/env" | cut -c1-120
osascript -l JavaScript -e "Application('$APP').quit()"; sleep 5; pkill -x Xcode || true; sleep 2
sh "$R/install.sh" --remove; defaults read com.apple.dt.Xcode Xcode.AlertEvents | grep -c "$R" && exit 1
[ "$(defaults read com.apple.dt.Xcode Xcode.AlertEvents | grep -c /usr/bin/true)" = 1 ]
echo "Xcode: PASS"
