# Kanti Tiny for Capacitor and Ionic

This plugin speaks English text in Capacitor and Ionic apps. The engine and the voice are plain C99, take 254 KB and make 24 kHz mono 16-bit PCM.

It supports Capacitor 6 and later on iOS (SwiftPM and CocoaPods) and Android (16 KB page-aligned native build).

## Install

Pack the plugin from a clone and install the file in your app:

```sh
git clone https://github.com/kantiai/kanti-sdk ../kanti-sdk
npm pack ../kanti-sdk/phones/capacitor
npm install ./kantiai-capacitor-kanti-tts-1.0.1.tgz
npx cap sync
```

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
