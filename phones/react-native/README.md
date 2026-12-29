# Kanti Tiny for React Native and Expo

This package speaks English text in React Native and Expo apps. The engine and the voice are plain C99, take 254 KB and make 24 kHz mono 16-bit PCM.

It works with the New Architecture (TurboModule), the Old Architecture and Expo Modules, and it links itself.

## Install

Pack the module from a clone and install the file in your app:

```sh
git clone https://github.com/kantiai/kanti-sdk ../kanti-sdk
npm pack ../kanti-sdk/phones/react-native
npm install ./kantiai-react-native-kanti-tts-1.0.0.tgz
```

Then build the app again with `npx expo run:ios` or `npx expo run:android`. In a bare React Native app, run `pod install` in `ios` first. Expo Go cannot load it, because it contains native code.

## Example

```ts
import { say, sayWav, stream, speak } from "@kantiai/react-native-kanti-tts";

const samples = await say("Your coffee is ready.");
const wav = await sayWav("Your coffee is ready.");
await stream("Hello from Kanti Tiny.", (chunk) => console.log(chunk.length));
await speak("Your coffee is ready.");
```

## API

- `sampleRate`: `24000`
- `defaultSeed`: `0x5EED1234`
- `say(text, seed?)`: returns `Promise<Int16Array>` (24 kHz mono 16-bit PCM)
- `sayWav(text, seed?)`: returns `Promise<Uint8Array>` (24 kHz mono 16-bit WAV)
- `stream(text, onSamples, seed?)`: streams 192-sample chunks as `Int16Array`
- `speak(text, seed?)`: synthesizes off the UI thread and plays through `AVAudioEngine` (iOS) or `AudioTrack` (Android)
- `stop()`: stops active playback
- Empty or whitespace text rejects with `KantiError` (`code: "EMPTY_TEXT"`). Long text is split automatically by the engine.

## Build from source

Run the tests from this folder:

```sh
./test/run.sh
```

## Licence

Apache-2.0. Ship `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` with your app.
