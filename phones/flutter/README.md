# Kanti TTS for Flutter

**Your Flutter app talks, even in airplane mode.** Text to speech (TTS) with a small English voice inside the app: 251 KB, no API key and no download at the first start. Every phone gets the same voice.

[![Type a sentence and hear it made in your browser](https://raw.githubusercontent.com/kantiai/kanti-tts/main/assets/card.png)](https://kantiai.com/?utm_source=pub&utm_medium=listing)

[Hear it at kantiai.com](https://kantiai.com/?utm_source=pub&utm_medium=listing) · [All toolkits](https://github.com/kantiai/kanti-sdk) · [A voice of your own](https://kantiai.com/for-products/)

## Start

1. In `pubspec.yaml`:

```yaml
dependencies:
  kanti_tts:
    git:
      url: https://github.com/kantiai/kanti-tts-flutter
      ref: v1.1.0
```

2. In your app:

```dart
import 'package:kanti_tts/kanti_tts_flutter.dart';

await KantiTtsFlutter.speak('Your coffee is ready.');
```

That is all. It works on Android, iOS and macOS. The voice speaks English only.

## API

- `KantiTts.sampleRate`: `24000`
- `KantiTts.defaultSeed`: `0x5EED1234`
- `KantiTts.say(text, {seed})`: returns `Future<Int16List>` (24 kHz mono 16-bit PCM)
- `KantiTts.sayWav(text, {seed})`: returns `Future<Uint8List>` (24 kHz mono 16-bit WAV)
- `KantiTts.stream(text, {seed})`: `Stream<Int16List>` yielding 192-sample chunks from a worker isolate
- `KantiTtsFlutter.speak(text, {seed})`: synthesizes off the UI isolate and plays via `AVAudioEngine` (iOS/macOS) or `AudioTrack` (Android)
- `KantiTtsFlutter.stop()`: stops active playback
- Empty or whitespace text throws `KantiException(KantiErrorCode.emptyText)`. One call takes up to about 1,000 characters. Give a longer text in parts.

## Test

`./test/run.sh` speaks 50 sentences and compares every sample. GitHub also builds a new app with the package for Android, iOS and macOS.

## Licence

Apache-2.0. Ship `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` with your app.
