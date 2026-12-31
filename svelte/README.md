# Your Svelte app reads aloud

![A face reads a line aloud, next to the code KantiSay text](https://cdn.jsdelivr.net/npm/kanti-tts-svelte@1/picture.svg)

One button or one function, for Svelte 5 and SvelteKit. **[Hear the voice](https://kantiai.com/?utm_source=npm_svelte&utm_medium=listing)**: type a line and listen. **[Try it in the Svelte playground](https://svelte.dev/playground/untitled#H4sIAAAAAAAAE3WTTY_TMBCG_8owcGihH9tSllWUdAUXhBaJw-4FYQ7eZJqaOrZlT_qhKP8d2WkX0MLBsj0zzzvjsd2hkQ1hht9s6-F-T5oJpHPgSVYBpLZthRNkqfRBmQqzjdSBJrhRmgJm3zvkk4t8NODkovbBuVlIYjjBRxnoX_bSGibDATPMQ-mV47UwAKpx1jN0cCcNq3t5mkDpSTKlPfSw8bYBgbu4nTKH6aAoMNKaGJiODAW8CiyZRgI_WVtBY71Rpp7Bw1YFcLImKKUBlno3Ezi-sI1tefsbXiZHaU1gSAmh-LOaUQfWfKE96Qx0nKBYP0ks4Q0sVvD67OnHwuTzp4MKk4d9DQdV8bYQuLi-Egh7RYeP9lgIvIIrWCzTEJj6kpfKl5qgjO4UXZ4uK18IfHctEDZK60Lgy82mWlxHw_w5u1pe2NXNmR0i_4p6f_OfqKRHWisXnhVzk4o5pvPE1anoUjf6xOXzsK_j7NZ5vCPpScKjMlW2l7qloovGHrw9hELg2yhqdVyuYg_y-YVZ53MXZR5bZmvAmlKrcld0o3Fsf7qmGdu61jSKyLhfd4MxOJI7ZWq4BYH3bJ1AyEDgg9Q7gX0-HxSHEs8MeW_97ayhEGRN_ZBamPzFdApfPfxsAwNvVchgOo3g5dWmV1gI_AyyAd5S-lEnaGRFMKSZndsZ_xcdGTP2LfU_-l9nJLnDlAMAAA)**: press Talk.

```sh
npm install kanti-tts-svelte
```

```svelte
<script>
  import { KantiSay } from "kanti-tts-svelte"
</script>

<KantiSay text="Good morning. This page can talk." />
```

That is a plain `<button>`. A click reads the text, a second click stops it, and it goes quiet when the component leaves the page. Style it with `class`.

The voice is part of your page: about 250 KB to download, and then it works offline. The words stay in the visitor's browser. There is no account, no API key and no bill per word. It sounds the same in Chrome, Safari, Firefox and Edge, which the voices built into browsers do not.

## Read a whole article

`textOf` collects the headings, paragraphs and lists, and leaves out code blocks and menus.

```svelte
<script>
  import { KantiSay, textOf } from "kanti-tts-svelte"
  let { children } = $props()
  let article
</script>

<KantiSay text={() => textOf(article)} label="Listen to this article" />
<article bind:this={article}>{@render children()}</article>
```

## Your own button, and a mouth that moves

```svelte
<script>
  import { createKanti } from "kanti-tts-svelte"
  let mouth = $state(2)
  const kanti = createKanti({ onLevel: level => mouth = 2 + 14 * level })
</script>

<svg width="120" viewBox="0 0 120 120">
  <circle cx="60" cy="60" r="56" fill="#ffd166" />
  <circle cx="42" cy="48" r="6" /><circle cx="78" cy="48" r="6" />
  <ellipse cx="60" cy="80" rx="16" ry={mouth} />
</svg>
<button onclick={() => kanti.toggle("My mouth moves with the sound.")}>{kanti.speaking ? "Stop" : "Talk"}</button>
<p>{kanti.error?.message}</p>
```

| Name | What it does |
|---|---|
| `speak(text)` | Says it. A line that is still playing stops first. Resolves with `true` when it was heard to the end |
| `stop()` | Stops at once |
| `toggle(text)` | Speaks, or stops when it is speaking |
| `speaking` | Reactive. `true` from the call to the last word |
| `error` | Reactive. The last error, or `null` |

Read them as `kanti.speaking` and `kanti.error`. `<KantiSay>` takes `text` (a string or a function), `label`, `stopLabel`, `onend`, `onerror`, `onlevel`, and everything a `<button>` takes. Its children get `speaking`.

## Good to know

- English only.
- Browsers play sound only after a click, a tap or a key press. Speak the first line from one of those. After that, lines can follow on their own.
- A long text starts after its first sentence. Put an empty line between paragraphs.
- The button is in the HTML that SvelteKit sends. Checked in Svelte 5.64 with SvelteKit, in development and in a production build.
- If you set a content security policy, allow `worker-src blob:` and `script-src 'wasm-unsafe-eval'`.

## More

- The same voice for [React and Next.js](https://www.npmjs.com/package/kanti-tts-react), [Vue](https://www.npmjs.com/package/kanti-tts-vue), [Angular](https://www.npmjs.com/package/kanti-tts-angular), [Solid](https://www.npmjs.com/package/kanti-tts-solid), [Astro](https://www.npmjs.com/package/kanti-tts-astro), [Three.js](https://www.npmjs.com/package/kanti-tts-three), [PixiJS](https://www.npmjs.com/package/kanti-tts-pixi), [Phaser](https://www.npmjs.com/package/kanti-tts-phaser), [PlayCanvas](https://www.npmjs.com/package/kanti-tts-playcanvas), [any page](https://www.npmjs.com/package/kanti-tts-player).
- For phones, games, chips and 20 programming languages: [kanti-sdk](https://github.com/kantiai/kanti-sdk).
- A voice made for your product: [kantiai.com](https://kantiai.com/for-products/?utm_source=npm_svelte&utm_medium=listing).

Apache-2.0. The voice comes with the package [kanti-tts](https://www.npmjs.com/package/kanti-tts), which holds its notices.
