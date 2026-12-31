# Your Electron app speaks

The voice is part of your app: about 250 KB, offline, the same on Mac, Windows and Linux. No server and no API key. **[Hear the voice](https://kantiai.com/?utm_source=github_electron&utm_medium=listing)**.

Run `npm install` and `npm start` in `example`. Type a sentence and click Speak. The sandboxed renderer hosts the worker. It needs no Node access.

```js
import "kanti-tts/element"
const input = document.querySelector("input")
const voice = document.querySelector("kanti-say")
input.oninput = () => voice.setAttribute("text", input.value)
voice.setAttribute("text", input.value)
```

Build the renderer from source with `npm run build`. Vite emits relative asset paths for `loadFile`.
