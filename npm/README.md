# Text to speech in the browser and in Node, voice included

![A face reads a line aloud, next to the code await speak("Good morning.")](https://raw.githubusercontent.com/kantiai/kanti-sdk/main/npm/picture.svg)

An English voice that runs where your JavaScript runs: in the browser, Node, Deno and Bun. No server, no API key, no bill per word, and it works offline. The same voice fits in 251 KB on a chip. **[Hear the voice](https://kantiai.com/?utm_source=npm&utm_medium=listing)**: type a line and listen.

Save this as `talk.html`, put it on your site and press the button.

```html
<button id="talk">Speak</button>
<script type="module">
  import { speak } from "https://cdn.jsdelivr.net/npm/kanti-tts@1.1.0/index.js"
  document.querySelector("#talk").onclick = () => speak("Hello, I am Kanti.")
</script>
```

In a project:

```sh
npm install kanti-tts
```

```js
import { speak } from "kanti-tts"

await speak("Good morning.")
```

## A button in plain HTML

`<kanti-say>` is a web component. It works in any page and in any framework.

```html
<script type="module" src="https://cdn.jsdelivr.net/npm/kanti-tts@1.1.0/element.js"></script>
<kanti-say label="Read aloud" text="Hello there."></kanti-say>
```

Use `text` or put a sentence between the tags. It sends `kanti-end` after the last word and `kanti-error` when something went wrong. Style it with `::part(button)` and `::part(status)`.

## Made for your framework

These add a stop button, long texts that start after the first sentence, and a value that moves a mouth.

[React and Next.js](https://www.npmjs.com/package/kanti-tts-react) · [Vue](https://www.npmjs.com/package/kanti-tts-vue) · [Svelte](https://www.npmjs.com/package/kanti-tts-svelte) · [Angular](https://www.npmjs.com/package/kanti-tts-angular) · [Solid](https://www.npmjs.com/package/kanti-tts-solid) · [Astro](https://www.npmjs.com/package/kanti-tts-astro) · [Three.js](https://www.npmjs.com/package/kanti-tts-three) · [PixiJS](https://www.npmjs.com/package/kanti-tts-pixi) · [Phaser](https://www.npmjs.com/package/kanti-tts-phaser) · [any page](https://www.npmjs.com/package/kanti-tts-player)

## Sound files and samples

```js
import { say, stream, wav, sampleRate } from "kanti-tts"

const pcm = await say("Good morning.")
console.log(pcm.length / sampleRate, "seconds")
const file = wav(pcm)
await stream("Good evening.", part => console.log(part.length))
```

Or from the command line:

```sh
npx kanti-tts "Hello there." out.wav
npx kanti-tts "Hello there." slow.wav --speed 0.8
```

## Faster or slower

```js
await speak("Please listen carefully.", { speed: 0.8 })
```

`speed` goes from 0.5, half as fast, to 2, twice as fast. The pitch stays the same. Without it, or at 1, you get the normal reading. Values beyond that range are held at its ends. In HTML write `<kanti-say speed="0.8">`.

| Function | What it does |
|---|---|
| `speak(text, options?)` | Plays the text. Resolves when it has ended |
| `say(text, options?)` | The samples as an `Int16Array`, 24000 a second, mono |
| `stream(text, onSamples, options?)` | Hands you the samples part by part while they are made |
| `wav(pcm)` | The bytes of a WAV file |

`options` is `{ speed, seed }`, or only a seed as a number.

## Good to know

- English only.
- The voice runs in a worker, so the page stays smooth. The worker picks the fastest of three WebAssembly builds that the browser can run: relaxed SIMD, SIMD or plain. All three give the same samples and share one copy of the voice.
- Browsers play sound only after a click, a tap or a key press. Without one, `speak` rejects with a `KantiError` and the code `GESTURE`. Blank text gives `TEXT` and a wrong seed gives `SEED`.
- Importing it during server rendering is safe. Call `speak` in the browser.
- If you set a content security policy, allow `worker-src blob:` and `script-src 'wasm-unsafe-eval'`.
- In Node, Deno and Bun, `speak` uses the player of the system: afplay, aplay or Windows PowerShell. On a server use `say` or `stream`. In Deno import `npm:kanti-tts@1`, and for `speak` allow it to run programs and to write temporary files.
- The same text, seed and speed give the same samples on every computer.

## More

- The same voice for phones, games, chips and 20 programming languages: [kanti-sdk](https://github.com/kantiai/kanti-sdk). To build this package from source, run `npm/build.sh` there with LLVM Clang and wasm-ld.
- A voice made for your product: [kantiai.com](https://kantiai.com/for-products/?utm_source=npm&utm_medium=listing).

The SIMD builds follow speed ideas from [Kanti Blood](https://github.com/fspecii/kanti-blood) by [fspecii](https://github.com/fspecii) and [warp-tts](https://github.com/chuanqisun/warp-tts) by [Chuanqi Sun](https://github.com/chuanqisun) (both Apache-2.0).

Apache-2.0. Ship LICENSE, NOTICE and CMUDICT-LICENSE with the voice.
