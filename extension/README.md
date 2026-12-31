# Select text, hear it read

A small Chrome extension that reads the selected words aloud. The text never leaves the browser. **[Hear the voice](https://kantiai.com/?utm_source=github_extension&utm_medium=listing)**.

In `example`, run `npm install` and `npm run build`. In Chrome's Extensions page, turn on developer mode and load the unpacked `dist` folder.

Select text on a web page. Click the extension, edit the selection if needed and press Speak. Keep the popup open during playback. The popup uses activeTab and scripting to read the selection on the current page.

```js
import { setWorkerURL, speak } from "./index.js"
setWorkerURL(chrome.runtime.getURL("worker.js"))
const button = document.querySelector("button")
const input = document.querySelector("input")
button.onclick = () => speak(input.value)
```

To rebuild from source run `npm run build`. It writes a local worker for Manifest V3.
