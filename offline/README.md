# A page that speaks without a network

A service worker keeps the page and the voice, about 250 KB. Turn off the network, reload, and it still talks. **[Hear the voice](https://kantiai.com/?utm_source=github_offline&utm_medium=listing)**.

Run `npm install`, `npm run build` and `npm start` in `example`. Visit `http://127.0.0.1:8080/`. Wait for Ready offline, disconnect and reload. Press Speak to play.

```js
import { speak } from "./index.js"
await navigator.serviceWorker.register("./sw.js")
await navigator.serviceWorker.ready
const button = document.querySelector("button")
button.onclick = () => speak("I work offline.")
```

To rebuild from source use `npm run build`. Serve `dist` on HTTPS or localhost. Each build names its cache from the file contents. The service worker stores the page and voice. Synthesis stays in a dedicated worker.
