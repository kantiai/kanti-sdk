# Kanti TTS for React Native and Expo

**Your app talks, even in airplane mode.** Text to speech (TTS) with a small English voice inside the app: 251 KB, no API key, no server and no download at the first start. Every phone gets the same voice.

[![Type a sentence and hear it made in your browser](https://raw.githubusercontent.com/kantiai/kanti-tts/main/assets/card.png)](https://kantiai.com/?utm_source=npm-react-native&utm_medium=listing)

[Hear it at kantiai.com](https://kantiai.com/?utm_source=npm-react-native&utm_medium=listing) · [All toolkits](https://github.com/kantiai/kanti-sdk) · [A voice of your own](https://kantiai.com/for-products/)

## Start

```sh
npm install @kantiai/react-native-kanti-tts
```

```tsx
import { Button } from "react-native";
import { speak } from "@kantiai/react-native-kanti-tts";

<Button title="Listen" onPress={() => speak("Your coffee is ready.")} />
```

Then build the app again: `npx expo run:ios` or `npx expo run:android`. In a bare React Native app, run `pod install` in `ios` first. It links itself, and it works with the New Architecture, the old one and Expo Modules. Expo Go cannot load it, because it contains native code.

## Why not the phone's own voice?

`expo-speech` and `react-native-tts` use the voice that is on the phone. It is different on every phone, and on some it is missing or needs the internet. This package brings its own voice, so what you test is what your users hear. It speaks English only.

## More than one button

```ts
import { say, sayWav, speak, stream, stop } from "@kantiai/react-native-kanti-tts";

const samples = await say("Your coffee is ready.");   // Int16Array, 24 kHz
const wav = await sayWav("Your coffee is ready.");    // a whole WAV file
await stream("Hello from Kanti.", (chunk) => console.log(chunk.length));
await speak("Please listen carefully.", { speed: 0.8 });
await stop();
```

## API

- `sampleRate`: `24000`
- `defaultSeed`: `0x5EED1234`
- `say(text, options?)`: returns `Promise<Int16Array>` (24 kHz mono 16-bit PCM)
- `sayWav(text, options?)`: returns `Promise<Uint8Array>` (24 kHz mono 16-bit WAV)
- `stream(text, onSamples, options?)`: streams 192-sample chunks as `Int16Array`
- `speak(text, options?)`: synthesizes off the UI thread and plays through `AVAudioEngine` (iOS) or `AudioTrack` (Android)
- `options` is `{ speed, seed }`, or only a seed as a number. `speed` goes from 0.5, half as fast, to 2, twice as fast. The pitch stays the same. At 1, the default, you get the normal reading. Values beyond that range are held at its ends.
- `stop()`: stops active playback
- Empty or whitespace text rejects with `KantiError` (`code: "EMPTY_TEXT"`). Long text is split after a sentence and spoken to its end.

## Test

`./test/run.sh` speaks 50 sentences through the package and compares every sample with the reference.

## Licence

Apache-2.0. Ship `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` with your app.
