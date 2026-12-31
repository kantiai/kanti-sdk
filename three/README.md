# Give any Three.js object a voice

![Two robots in a Three.js scene. The mouth of the left one is open while it speaks](https://cdn.jsdelivr.net/npm/kanti-tts-three@1/picture.webp)

The sound comes from the object's place in the scene, and one value moves the mouth. **[Hear the voice](https://kantiai.com/?utm_source=npm_three&utm_medium=listing)**: type a line and listen.

```sh
npm install kanti-tts-three three
```

```js
import { AudioListener } from "three"
import { KantiVoice } from "kanti-tts-three"

const listener = new AudioListener()
camera.add(listener)

const voice = new KantiVoice(listener)
robot.add(voice)                                   // the sound now comes from the robot

addEventListener("pointerdown", () => voice.speak("We have a clear path to the moon."))
renderer.setAnimationLoop(() => {
  mouth.scale.y = 0.02 + 0.13 * voice.level        // 0 to 1, the loudness now
  renderer.render(scene, camera)
})
```

Here `robot` and `mouth` are your own objects. Turn the camera, and the voice moves from one ear to the other.

There is nothing to record and nothing to host: change a line of dialogue and the voice says the new one. About 250 KB to download, and then it works offline. No server, no API key, no cost per line.

## A conversation

`speak` resolves with `true` when the line was heard to its end.

```js
if (await left.speak("Do you hear me on your left?"))
  await right.speak("Yes. And I am on your right.")
```

## What you can call

`KantiVoice` is a Three.js `PositionalAudio`, so `setRefDistance`, `setVolume`, `setDirectionalCone` and `setFilter` work as you know them.

| Name | What it does |
|---|---|
| `voice.speak(text)` | Says it. A line that is still playing stops first |
| `voice.stop()` | Stops at once. Taking the voice out of its parent does the same |
| `voice.toggle(text)` | Speaks, or stops when it is speaking |
| `voice.level` | The loudness now, 0 to 1 |
| `voice.speaking` | `true` or `false` |
| `new KantiVoice(listener, { onSpeaking, onLevel })` | The same two as callbacks |

## Good to know

- English only.
- Browsers play sound only after a click, a tap or a key press. Speak the first line from one of those. After that, lines can follow on their own.
- A long text starts after its first sentence. Put an empty line between paragraphs.
- Checked in Three.js 0.188 with its own types.
- If you set a content security policy, allow `worker-src blob:` and `script-src 'wasm-unsafe-eval'`.

## More

- The same voice for [React and Next.js](https://www.npmjs.com/package/kanti-tts-react), [Vue](https://www.npmjs.com/package/kanti-tts-vue), [Svelte](https://www.npmjs.com/package/kanti-tts-svelte), [Angular](https://www.npmjs.com/package/kanti-tts-angular), [Solid](https://www.npmjs.com/package/kanti-tts-solid), [Astro](https://www.npmjs.com/package/kanti-tts-astro), [PixiJS](https://www.npmjs.com/package/kanti-tts-pixi), [Phaser](https://www.npmjs.com/package/kanti-tts-phaser), [PlayCanvas](https://www.npmjs.com/package/kanti-tts-playcanvas), [any page](https://www.npmjs.com/package/kanti-tts-player).
- For phones, games, chips and 20 programming languages: [kanti-sdk](https://github.com/kantiai/kanti-sdk).
- A voice made for your product: [kantiai.com](https://kantiai.com/for-products/?utm_source=npm_three&utm_medium=listing).

Apache-2.0. The voice comes with the package [kanti-tts](https://www.npmjs.com/package/kanti-tts), which holds its notices.
