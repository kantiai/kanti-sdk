# A small English voice that speaks offline, 254 KB

Hear it: https://kantiai.com/?utm_source=npm&utm_medium=listing

Text to speech, tts, offline, speech, voice, accessibility. English only, 24 kHz mono, engine included, no network call. A custom voice is at https://kantiai.com/for-products/.

```sh
npm install @kantiai/capacitor-kanti-tts
npx cap sync
```

```ts
import { KantiTts } from "@kantiai/capacitor-kanti-tts";
const pcm = await KantiTts.say("Your coffee is ready.");
```

@capacitor-community/text-to-speech uses the device voice, which can be missing or online. This plugin ships the voice inside the app. It supports Capacitor 6 and later on iOS (SwiftPM and CocoaPods) and Android (16 KB page-aligned native build).

## Example

```ts
import { KantiTts } from "@kantiai/capacitor-kanti-tts";

const pcm = await KantiTts.say("Your coffee is ready.");
const wav = await KantiTts.sayWav("Your coffee is ready.");
await KantiTts.stream("Hello from Kanti Tiny.", (chunk) => console.log(chunk.length));
await KantiTts.speak("Your coffee is ready.");
```

## API

- `KantiTts.sampleRate`: `24000`
- `KantiTts.defaultSeed`: `0x5EED1234`
- `KantiTts.say(text, seed?)`: returns `Promise<Int16Array>` (24 kHz mono 16-bit PCM)
- `KantiTts.sayWav(text, seed?)`: returns `Promise<Uint8Array>` (24 kHz mono 16-bit WAV)
- `KantiTts.stream(text, onSamples, seed?)`: delivers 192-sample chunks as `Int16Array`
- `KantiTts.speak(text, seed?)`: synthesizes off the UI thread and plays through `AVAudioEngine` (iOS) or `AudioTrack` (Android)
- `KantiTts.stop()`: stops active playback
- Empty or whitespace text rejects with `KantiError` (`code: "EMPTY_TEXT"`). Long text is split automatically by the engine.

## Build from source

Run the tests from this folder:

```sh
./test/run.sh
```

## Licence

Apache-2.0. Ship `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` with your app.
