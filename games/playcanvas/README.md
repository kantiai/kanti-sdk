# Kanti Tiny for PlayCanvas

Your characters speak. A small English voice that runs offline in the browser, 254 KB.

**[Hear it](https://kantiai.com/?utm_source=npm_playcanvas&utm_medium=listing)**: type a line and listen.

There is no server, no API key, no cost per line and nothing to record. Change a line of dialogue and the voice changes with it.

## Quick start with the engine

```sh
npm install kanti-tts-playcanvas
```

```js
import { forEntity } from "kanti-tts-playcanvas"

const voice = forEntity(npc)
npc.on("loudness", level => mouth.setLocalScale(1, 0.1 + level, 1))
app.mouse.on("mousedown", () => voice.speak("Welcome back."))
```

## Quick start in the Editor

1. Upload `KantiTiny.js` from this package as a script asset.
2. Add the script `kantiSay` to your character.
3. Call `entity.script.kantiSay.speak("Welcome back.")` after a click. The entity fires `loudness`.

Tested in PlayCanvas engine 2.25, outside the Editor.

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
