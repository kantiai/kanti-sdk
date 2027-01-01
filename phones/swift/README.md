# Kanti Tiny for Swift

This Swift package speaks English text on Apple devices. The engine and the voice are plain C99, take 251 KB and make 24 kHz mono 16-bit PCM.

It supports iOS 13, macOS 11, tvOS 13, watchOS 6 and visionOS 1 and later.

## Install

Clone the repository next to your app:

```sh
git clone https://github.com/kantiai/kanti-sdk ../kanti-sdk
```

In Xcode, choose **File > Add Package Dependencies... > Add Local...** and select `kanti-sdk/phones/swift`. In a `Package.swift`, add the path and the product:

```swift
dependencies: [
    .package(path: "../kanti-sdk/phones/swift")
],
targets: [
    .executableTarget(name: "MyApp", dependencies: [
        .product(name: "KantiTTS", package: "swift")
    ])
]
```

## Example

```swift
import KantiTTS

let samples = try await Kanti.say("Your coffee is ready.")
let wavData = try await Kanti.sayWav("Your coffee is ready.")
for try await chunk in Kanti.stream("Hello from Kanti Tiny.") { print(chunk.count) }
try await Kanti.speak("Your coffee is ready.")
try await Kanti.speak("Please listen carefully.", speed: 0.8)
```

## API

- `Kanti.sampleRate`: `24000`
- `Kanti.defaultSeed`: `0x5EED1234`
- `Kanti.say(_:seed:speed:)`: returns `[Int16]` mono 24 kHz PCM (sync and async)
- `Kanti.sayWav(_:seed:speed:)`: returns a 24 kHz mono 16-bit WAV as `Data` (sync and async)
- `Kanti.stream(_:seed:speed:)`: `AsyncThrowingStream<[Int16], Error>` yielding 192-sample chunks (plus a callback overload)
- `Kanti.speak(_:seed:speed:)`: synthesizes off the main thread and plays audio through `AVAudioEngine`
- `speed` goes from 0.5, half as fast, to 2, twice as fast. The pitch stays the same. At 1, the default, you get the normal reading. Values beyond that range are held at its ends.
- `Kanti.stop()`: stops active playback
- Empty or whitespace text throws `KantiError.emptyText`. Long text is split after a sentence and spoken to its end.

## Build from source

Run the tests from this folder:

```sh
swift test
```

## Licence

Apache-2.0. Ship `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` with your app.
