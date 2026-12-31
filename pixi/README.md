# PixiJS characters that talk

![A round character with two leaves speaks, and its mouth moves](https://cdn.jsdelivr.net/npm/kanti-tts-pixi@1/picture.webp)

Give a sprite a line of text. It says it, and its mouth moves with the sound. **[Hear the voice](https://kantiai.com/?utm_source=npm_pixi&utm_medium=listing)**: type a line and listen.

```sh
npm install kanti-tts-pixi pixi.js
```

```js
import { voiceFor } from "kanti-tts-pixi"

const voice = voiceFor(fern)                                // any Container or Sprite
fern.on("loudness", level => mouth.scale.y = 1 + 5 * level) // 0 to 1, on every frame

fern.eventMode = "static"
fern.on("pointertap", () => voice.speak("Follow me to the hidden garden."))
```

Here `fern` and `mouth` are your own objects.

There is nothing to record and nothing to host: change a line of dialogue and the voice says the new one. About 250 KB to download, and then it works offline. No server, no API key, no cost per line.

## What you can call

| Name | What it does |
|---|---|
| `voice.speak(text)` | Says it. A line that is still playing stops first. Resolves with `true` when it was heard to the end |
| `voice.stop()` | Stops at once. It also stops when the character leaves the stage or is destroyed |
| `voice.toggle(text)` | Speaks, or stops when it is speaking |
| `voice.level` | The loudness now, 0 to 1, for your own ticker |
| `voice.speaking` | `true` or `false` |
| `"loudness"` event | The loudness on every frame |
| `"speaking"` event | `true` when a line starts, `false` when it ends |

## Good to know

- English only.
- Browsers play sound only after a click, a tap or a key press. Speak the first line from one of those. After that, lines can follow on their own.
- A long text starts after its first sentence. Put an empty line between paragraphs.
- Checked in PixiJS 8.24 with its own types.
- If you set a content security policy, allow `worker-src blob:` and `script-src 'wasm-unsafe-eval'`.

## More

- The same voice for [React and Next.js](https://www.npmjs.com/package/kanti-tts-react), [Vue](https://www.npmjs.com/package/kanti-tts-vue), [Svelte](https://www.npmjs.com/package/kanti-tts-svelte), [Angular](https://www.npmjs.com/package/kanti-tts-angular), [Solid](https://www.npmjs.com/package/kanti-tts-solid), [Astro](https://www.npmjs.com/package/kanti-tts-astro), [Three.js](https://www.npmjs.com/package/kanti-tts-three), [Phaser](https://www.npmjs.com/package/kanti-tts-phaser), [PlayCanvas](https://www.npmjs.com/package/kanti-tts-playcanvas), [any page](https://www.npmjs.com/package/kanti-tts-player).
- For phones, games, chips and 20 programming languages: [kanti-sdk](https://github.com/kantiai/kanti-sdk).
- A voice made for your product: [kantiai.com](https://kantiai.com/for-products/?utm_source=npm_pixi&utm_medium=listing).

Apache-2.0. The voice comes with the package [kanti-tts](https://www.npmjs.com/package/kanti-tts), which holds its notices.
