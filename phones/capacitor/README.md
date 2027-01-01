# Kanti TTS for Capacitor and Ionic

**Your app talks, even in airplane mode.** Text to speech (TTS) with a small English voice inside the app: 251 KB, no API key, no server and no download at the first start. Every phone gets the same voice.

[![Type a sentence and hear it made in your browser](https://raw.githubusercontent.com/kantiai/kanti-tts/main/assets/card.png)](https://kantiai.com/?utm_source=npm-capacitor&utm_medium=listing)

[Hear it at kantiai.com](https://kantiai.com/?utm_source=npm-capacitor&utm_medium=listing) · [All toolkits](https://github.com/kantiai/kanti-sdk) · [A voice of your own](https://kantiai.com/for-products/)

## Start

```sh
npm install @kantiai/capacitor-kanti-tts
npx cap sync
```

```ts
import { KantiTts } from "@kantiai/capacitor-kanti-tts";

button.onclick = () => KantiTts.speak("Your coffee is ready.");
```

It works with Capacitor 6 to 9, on iPhone with Swift Package Manager or CocoaPods, and on Android.

## Why not the phone's own voice?

`@capacitor-community/text-to-speech` uses the voice that is on the phone. It is different on every phone, and on some it is missing or needs the internet. This plugin brings its own voice, so what you test is what your users hear. It speaks English only.

## More than one button

```ts
const pcm = await KantiTts.say("Your coffee is ready.");      // Int16Array, 24 kHz
const wav = await KantiTts.sayWav("Your coffee is ready.");   // a whole WAV file
await KantiTts.stream("Hello from Kanti.", (chunk) => console.log(chunk.length));
await KantiTts.speak("Please listen carefully.", { speed: 0.8 });
await KantiTts.stop();
```

## API

- `KantiTts.sampleRate`: `24000`
- `KantiTts.defaultSeed`: `0x5EED1234`
- `KantiTts.say(text, options?)`: returns `Promise<Int16Array>` (24 kHz mono 16-bit PCM)
- `KantiTts.sayWav(text, options?)`: returns `Promise<Uint8Array>` (24 kHz mono 16-bit WAV)
- `KantiTts.stream(text, onSamples, options?)`: delivers 192-sample chunks as `Int16Array`
- `KantiTts.speak(text, options?)`: synthesizes off the UI thread and plays through `AVAudioEngine` (iOS) or `AudioTrack` (Android)
- `options` is `{ speed, seed }`, or only a seed as a number. `speed` goes from 0.5, half as fast, to 2, twice as fast. The pitch stays the same. At 1, the default, you get the normal reading. Values beyond that range are held at its ends.
- `KantiTts.stop()`: stops active playback
- Empty or whitespace text rejects with `KantiError` (`code: "EMPTY_TEXT"`). Long text is split after a sentence and spoken to its end.

## Test

`./test/run.sh` speaks 50 sentences through the package and compares every sample with the reference.

## Licence

Apache-2.0. Ship `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` with your app.
