# A Listen button for every Astro post

![A face reads a line aloud, next to the code KantiSay](https://cdn.jsdelivr.net/npm/kanti-tts-astro@1/picture.svg)

Put one line in your layout, and every post reads itself aloud in the reader's browser. **[Hear the voice](https://kantiai.com/?utm_source=npm_astro&utm_medium=listing)**: type a line and listen.

```sh
npm install kanti-tts-astro
```

```astro
---
import { KantiSay } from "kanti-tts-astro"
---
<article>
  <KantiSay label="Listen to this post" />
  <slot />
</article>
```

It finds the `<article>` around it and reads the headings, paragraphs and lists. Code blocks, menus and buttons stay silent. A second click stops it, and so does a click to the next page, also with `<ClientRouter />`.

The voice is part of your page: about 250 KB to download, and then it works offline. The words stay in the visitor's browser. There is no account, no API key and no bill per word. It sounds the same in Chrome, Safari, Firefox and Edge, which the voices built into browsers do not. There is no audio file to make, to host or to forget when you edit a post.

## Choose what it reads

```astro
<KantiSay text="Good morning. This page can talk." />
<KantiSay read="#summary" label="Hear the summary" />
```

| Prop | What it does |
|---|---|
| `text` | Says exactly this |
| `read` | A CSS selector for the part to read. Without it, the article around the button, or the first `<article>` or `<main>` |
| `label`, `stopLabel` | The two labels. "Listen" and "Stop" when you leave them out |
| `class` and the rest | Go to the `<button>` |

To keep something silent, put `data-kanti-skip` on it.

The button sends `kanti-end`, `kanti-error` and `kanti-level` events, the last with the loudness from 0 to 1 on every frame.

## Good to know

- English only.
- Browsers play sound only after a click, a tap or a key press. Speak the first line from one of those. After that, lines can follow on their own.
- A long text starts after its first sentence. Put an empty line between paragraphs.
- The button is in the HTML that Astro builds, and its script loads on pages that have the button. Checked in Astro 7.5.
- If you set a content security policy, allow `worker-src blob:` and `script-src 'wasm-unsafe-eval'`.

## More

- The same voice for [React and Next.js](https://www.npmjs.com/package/kanti-tts-react), [Vue](https://www.npmjs.com/package/kanti-tts-vue), [Svelte](https://www.npmjs.com/package/kanti-tts-svelte), [Angular](https://www.npmjs.com/package/kanti-tts-angular), [Solid](https://www.npmjs.com/package/kanti-tts-solid), [Three.js](https://www.npmjs.com/package/kanti-tts-three), [PixiJS](https://www.npmjs.com/package/kanti-tts-pixi), [Phaser](https://www.npmjs.com/package/kanti-tts-phaser), [PlayCanvas](https://www.npmjs.com/package/kanti-tts-playcanvas), [any page](https://www.npmjs.com/package/kanti-tts-player).
- For phones, games, chips and 20 programming languages: [kanti-sdk](https://github.com/kantiai/kanti-sdk).
- A voice made for your product: [kantiai.com](https://kantiai.com/for-products/?utm_source=npm_astro&utm_medium=listing).

Apache-2.0. The voice comes with the package [kanti-tts](https://www.npmjs.com/package/kanti-tts), which holds its notices.
