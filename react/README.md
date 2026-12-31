# Your React app reads aloud

![A face reads a line aloud, next to the code KantiSay text](https://cdn.jsdelivr.net/npm/kanti-tts-react@1/picture.svg)

One button or one hook, for React 18 and 19 and for Next.js. **[Hear the voice](https://kantiai.com/?utm_source=npm_react&utm_medium=listing)**: type a line and listen.

```sh
npm install kanti-tts-react
```

```jsx
import { KantiSay } from "kanti-tts-react"

export default function Post() {
  return <KantiSay text="Good morning. This page can talk.">Listen</KantiSay>
}
```

That is a plain `<button>`. A click reads the text, a second click stops it, and it goes quiet when the component leaves the page. Style it with `className`.

The voice is part of your page: about 250 KB to download, and then it works offline. The words stay in the visitor's browser. There is no account, no API key and no bill per word. It sounds the same in Chrome, Safari, Firefox and Edge, which the voices built into browsers do not.

## Read a whole article

`textOf` collects the headings, paragraphs and lists, and leaves out code blocks and menus.

```jsx
import { useRef } from "react"
import { KantiSay, textOf } from "kanti-tts-react"

export default function Article({ children }) {
  const article = useRef(null)
  return <>
    <KantiSay text={() => textOf(article.current)}>Listen to this article</KantiSay>
    <article ref={article}>{children}</article>
  </>
}
```

## Your own button, and a mouth that moves

```jsx
import { useRef } from "react"
import { useKanti } from "kanti-tts-react"

export default function Face() {
  const mouth = useRef(null)
  const { toggle, speaking, error } = useKanti({
    onLevel: level => mouth.current?.setAttribute("ry", 2 + 14 * level)
  })
  return <>
    <svg width="120" viewBox="0 0 120 120">
      <circle cx="60" cy="60" r="56" fill="#ffd166" />
      <circle cx="42" cy="48" r="6" /><circle cx="78" cy="48" r="6" />
      <ellipse ref={mouth} cx="60" cy="80" rx="16" ry="2" />
    </svg>
    <button onClick={() => toggle("My mouth moves with the sound.")}>{speaking ? "Stop" : "Talk"}</button>
    <p>{error?.message}</p>
  </>
}
```

| Name | What it does |
|---|---|
| `speak(text)` | Says it. A line that is still playing stops first. Resolves with `true` when it was heard to the end |
| `stop()` | Stops at once |
| `toggle(text)` | Speaks, or stops when it is speaking |
| `speaking` | `true` from the call to the last word |
| `error` | The last error, or `null` |

`onLevel` gives the loudness, 0 to 1, on every frame, and does not render your component again.

`<KantiSay>` takes `text` (a string or a function), `stopLabel`, `onEnd`, `onError`, `onLevel`, and everything a `<button>` takes. Give it a function as its child to draw the label yourself: `{speaking => speaking ? <Pause /> : <Play />}`.

## Next.js

It works in the App Router as it is. You can put `<KantiSay text="...">` straight into a server component, because the package marks itself as client code. The button is in the HTML that your server sends.

## Good to know

- English only.
- Browsers play sound only after a click, a tap or a key press. Speak the first line from one of those. After that, lines can follow on their own.
- A long text starts after its first sentence. Put an empty line between paragraphs.
- Checked in React 19.3 and Next.js 16.5, in development and in production builds.
- If you set a content security policy, allow `worker-src blob:` and `script-src 'wasm-unsafe-eval'`.

## More

- The same voice for [Vue](https://www.npmjs.com/package/kanti-tts-vue), [Svelte](https://www.npmjs.com/package/kanti-tts-svelte), [Angular](https://www.npmjs.com/package/kanti-tts-angular), [Solid](https://www.npmjs.com/package/kanti-tts-solid), [Astro](https://www.npmjs.com/package/kanti-tts-astro), [Three.js](https://www.npmjs.com/package/kanti-tts-three), [PixiJS](https://www.npmjs.com/package/kanti-tts-pixi), [Phaser](https://www.npmjs.com/package/kanti-tts-phaser), [PlayCanvas](https://www.npmjs.com/package/kanti-tts-playcanvas), [any page](https://www.npmjs.com/package/kanti-tts-player).
- For phones, games, chips and 20 programming languages: [kanti-sdk](https://github.com/kantiai/kanti-sdk).
- A voice made for your product: [kantiai.com](https://kantiai.com/for-products/?utm_source=npm_react&utm_medium=listing).

Apache-2.0. The voice comes with the package [kanti-tts](https://www.npmjs.com/package/kanti-tts), which holds its notices.
