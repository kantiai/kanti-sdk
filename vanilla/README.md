# Your web page can talk

![A face reads a line aloud, next to the code voice.speak](https://cdn.jsdelivr.net/npm/kanti-tts-player@1/picture.svg)

One line of JavaScript to speak, one to stop, and a value that moves a mouth. **[Hear the voice](https://kantiai.com/?utm_source=npm_player&utm_medium=listing)**: type a line and listen.

```html
<button id="talk">Listen</button>
<script type="module">
  import { createVoice } from "https://esm.sh/kanti-tts-player@1"

  const button = document.querySelector("#talk")
  const voice = createVoice({ onSpeaking: on => button.textContent = on ? "Stop" : "Listen" })
  button.onclick = () => voice.toggle("Good morning. This page can talk.")
</script>
```

Save that as a file, open it in Chrome, Edge or Firefox, and press the button. Safari wants the page from a web server. In a project:

```sh
npm install kanti-tts-player
```

The voice is part of your page: about 250 KB to download, and then it works offline. The words stay in the visitor's browser. There is no account, no API key and no bill per word. It sounds the same in Chrome, Safari, Firefox and Edge, which the voices built into browsers do not.

## Read a whole article

`textOf` collects the headings, paragraphs and lists, and leaves out code blocks and menus.

```js
import { createVoice, textOf } from "kanti-tts-player"

const voice = createVoice()
document.querySelector("#listen").onclick = () => voice.toggle(textOf(document.querySelector("article")))
```

## A mouth that moves

```js
const voice = createVoice({
  onLevel: level => mouth.style.height = 4 + 28 * level + "px"   // 0 to 1, on every frame
})
```

## What you can call

| Name | What it does |
|---|---|
| `createVoice({ onSpeaking, onLevel, output })` | One voice, one line at a time. Make one for each character. `output` is an `AudioNode` of yours, for volume or effects |
| `voice.speak(text)` | Says it. A line that is still playing stops first. Resolves with `true` when it was heard to the end, with `false` when it was stopped |
| `voice.stop()` | Stops at once |
| `voice.toggle(text)` | Speaks, or stops when it is speaking |
| `voice.level`, `voice.speaking` | The loudness now, 0 to 1, and `true` or `false` |
| `textOf(element)` | The words of an article. Put `data-kanti-skip` on a part to leave it out |
| `say(text)`, `wav(samples)` | 24 kHz samples without playing them, and the bytes of a WAV file |

`speak` rejects with an error that has a `code`. `GESTURE` means that the browser wants a click first.

## Good to know

- English only.
- Browsers play sound only after a click, a tap or a key press. Speak the first line from one of those. After that, lines can follow on their own.
- A long text starts after its first sentence. Put an empty line between paragraphs.
- Checked in Chromium, in Firefox and in WebKit, the engine of Safari. The same 50 sentences give the same samples, bit for bit, in all three.
- If you set a content security policy, allow `worker-src blob:` and `script-src 'wasm-unsafe-eval'`.

## More

- The same voice for [React and Next.js](https://www.npmjs.com/package/kanti-tts-react), [Vue](https://www.npmjs.com/package/kanti-tts-vue), [Svelte](https://www.npmjs.com/package/kanti-tts-svelte), [Angular](https://www.npmjs.com/package/kanti-tts-angular), [Solid](https://www.npmjs.com/package/kanti-tts-solid), [Astro](https://www.npmjs.com/package/kanti-tts-astro), [Three.js](https://www.npmjs.com/package/kanti-tts-three), [PixiJS](https://www.npmjs.com/package/kanti-tts-pixi), [Phaser](https://www.npmjs.com/package/kanti-tts-phaser), [PlayCanvas](https://www.npmjs.com/package/kanti-tts-playcanvas).
- For phones, games, chips and 20 programming languages: [kanti-sdk](https://github.com/kantiai/kanti-sdk).
- A voice made for your product: [kantiai.com](https://kantiai.com/for-products/?utm_source=npm_vanilla&utm_medium=listing).

Apache-2.0. The voice comes with the package [kanti-tts](https://www.npmjs.com/package/kanti-tts), which holds its notices.
