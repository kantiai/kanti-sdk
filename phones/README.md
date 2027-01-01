# Kanti Tiny SDKs for Phones

These packages speak English text on a phone with no server and no API key. The engine and the voice are plain C99, take 251 KB and make 24 kHz mono 16-bit PCM.

Every package compiles the unchanged C99 engine from `engine/` with `-DKT_WEIGHTS='"kt_weights.h"' -ffp-contract=off` and no fast-math. Clone the repository next to your app, and then follow the guide for your platform:

```sh
git clone https://github.com/kantiai/kanti-sdk ../kanti-sdk
```

## Packages

| Platform | Folder | Package name |
|---|---|---|
| Swift (iOS 13+, macOS 11+, tvOS, watchOS, visionOS) | [swift/](swift/README.md) | `KantiTTS` |
| Kotlin / Android (AAR, 16 KB page aligned) | [android/](android/README.md) | `com.kantiai:kanti-tts` |
| React Native + Expo | [react-native/](react-native/README.md) | `@kantiai/react-native-kanti-tts` |
| Flutter (`dart:ffi`) | [flutter/](flutter/README.md) | `kanti_tts` |
| Capacitor / Ionic | [capacitor/](capacitor/README.md) | `@kantiai/capacitor-kanti-tts` |
| Kotlin Multiplatform | [kmp/](kmp/README.md) | `com.kantiai:kanti-tts-kmp` |

## Syncing the C engine

Never hand-edit copies of the C engine. Sync and verify all copies against upstream `SHA256SUMS`:

```sh
./engine/sync.sh /path/to/kanti-tts
./engine/sync.sh --check
```

## Shared API shape

Every SDK follows the same contract, spelled in local idioms:

- `say(text, seed?)`: returns 24 kHz mono 16-bit PCM samples (and `sayWav(text, seed?)` returns a 24 kHz mono WAV)
- `stream(text, onSamples, seed?)`: delivers 192-sample (8 ms) chunks as they are synthesized
- `speak(text, seed?)`: synthesizes off the UI thread and plays audio on the device
- Swift, Android, React Native and Capacitor also take a `speed` from 0.5 to 2. Flutter and Kotlin Multiplatform do not have it yet
- `sampleRate`: `24000`, default `seed`: `0x5EED1234`
- Empty or whitespace text returns a clear typed error; Swift, Android, React Native and Capacitor split a long text and speak it to its end, Flutter and Kotlin Multiplatform take up to about 1,000 characters per call
- Calls are serialized behind a lock or single worker because the C engine holds static state

## Licence

Apache-2.0. Every package ships `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE`.
