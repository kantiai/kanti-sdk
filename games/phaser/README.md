# Kanti Tiny for Phaser

Your characters speak. A small English voice that runs offline in the browser, 254 KB.

**[Hear it](https://kantiai.com/?utm_source=npm_phaser&utm_medium=listing)**: type a line and listen.

There is no server, no API key, no cost per line and nothing to record. Change a line of dialogue and the voice changes with it.

## Quick start

```sh
npm install kanti-tts-phaser
```

```js
import { forScene } from "kanti-tts-phaser"

// in create()
const voice = forScene(this)
this.events.on("loudness", level => { mouth.scaleY = 1 + level * 6 })
this.input.on("pointerdown", () => voice.speak("Welcome back."))
```

Without a bundler, add one script after Phaser and use `Kanti.forScene(this)`:

```html
<script src="https://cdn.jsdelivr.net/npm/kanti-tts-phaser@1.1.0"></script>
```

Tested in Phaser 4.3 and 3.90. The voice stops by itself when the scene shuts down.

## What you can call

| Call | What it does |
|---|---|
| `voice.speak(text)` | Plays the line. Resolves when it has been heard |
| `voice.stop()` | Stops at once |
| `voice.say(text)` | Gives you 24 kHz mono samples and plays nothing |
| `attach(level => ...)` | A voice with your own loudness callback |
| `wav(samples)` | The bytes of a WAV file |

Browsers allow sound only after a click, a tap or a key press, so speak the first line from one of those. English only. The same text always gives the same samples, so a line you tested is the line your players hear.

Your content security policy must allow blob workers and WebAssembly.

## More

- A voice made for your game: https://kantiai.com/for-products/
- The same voice for Godot, Unity, Defold, Ren'Py and other engines: https://github.com/kantiai/kanti-sdk/tree/main/games

Apache-2.0. Ship `LICENSE`, `NOTICE` and `CMUDICT-LICENSE` with your game.
