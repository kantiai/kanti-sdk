# Kanti Tiny for Flutter (`dart:ffi`)

This package speaks English text in Flutter apps. The engine and the voice are plain C99, take 254 KB and make 24 kHz mono 16-bit PCM.

It calls the engine through `dart:ffi` on background isolates, so the UI thread is never blocked.

## Install

Add the package from GitHub to `pubspec.yaml`, and run `flutter pub get`:

```yaml
dependencies:
  kanti_tts:
    git:
      url: https://github.com/kantiai/kanti-sdk
      path: phones/flutter
```

## Example

```dart
import 'package:kanti_tts/kanti_tts_flutter.dart';

final pcm = await KantiTts.say('Your coffee is ready.');
final wav = await KantiTts.sayWav('Your coffee is ready.');
await for (final chunk in KantiTts.stream('Hello from Kanti Tiny.')) { print(chunk.length); }
await KantiTtsFlutter.speak('Your coffee is ready.');
```

## API

- `KantiTts.sampleRate`: `24000`
- `KantiTts.defaultSeed`: `0x5EED1234`
- `KantiTts.say(text, {seed})`: returns `Future<Int16List>` (24 kHz mono 16-bit PCM)
- `KantiTts.sayWav(text, {seed})`: returns `Future<Uint8List>` (24 kHz mono 16-bit WAV)
- `KantiTts.stream(text, {seed})`: `Stream<Int16List>` yielding 192-sample chunks from a worker isolate
- `KantiTtsFlutter.speak(text, {seed})`: synthesizes off the UI isolate and plays via `AVAudioEngine` (iOS/macOS) or `AudioTrack` (Android)
- `KantiTtsFlutter.stop()`: stops active playback
- Empty or whitespace text throws `KantiException(KantiErrorCode.emptyText)`. Long text is split automatically by the engine.

## Build from source

Run the tests from this folder:

```sh
./test/run.sh
```

## Licence

Apache-2.0. Ship `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` with your app.
