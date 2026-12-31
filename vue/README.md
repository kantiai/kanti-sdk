# Your Vue app reads aloud

![A face reads a line aloud, next to the code KantiSay text](https://cdn.jsdelivr.net/npm/kanti-tts-vue@1/picture.svg)

One button or one composable, for Vue 3. **[Hear the voice](https://kantiai.com/?utm_source=npm_vue&utm_medium=listing)**: type a line and listen. **[Try it in the Vue playground](https://play.vuejs.org/#eNp1U01vnDAU/CvT10vSLpDdbtMIAUl7qapW6iE5+uKyXiBrbMs2ZCPEf68M7LZR2gPCfm9m/D4HcrZMPhsT952glDJX2sZ4OOE7UzDVtEZbjwFW7DFib3ULRn0nGP3l/M6Vb+758wqdE9PlD/YQrpH3LlpYpVbOw4ujRx5kLxh91XqHVlvVqCrGQ904GF4JlFzBc3mIGV2eiK3ufL0wN2frAK+rSooVnBH80KhqBWGtthiRn6O6GKDVD9ELmUKGH/JiFox7LjuBHBu8x3qLd4t/vGQqS+aiFEwxlXnRGsm9KJgCMtdXeGp2vs4Zra+vGKFvxNMXfcwZXeEK6830MZrgQFY2tpQCZQBM+PL5dLI5o4/XjLBvpMwZvd3vd+vrYEj+xd5uTuztzcKesS9Qn27+g1oUhZSNca8CupkCOk5ZMUJqg3Gq1JmcJa6v5pMpstBPbgVHH7V6J0L8wRRU9JPLGX0I0lqG4zbUI0tOlCJLzKzzq/NeK9yVsikPQWHq6UUAXjIqhuHcXdyC0b3XJgQHRg9cHhhhHLNkFjkFNgzzHNzGrXAuDFXAmKmXQPYmivDT4rELI1k3LkUUzdTTTE+TmjP6Bt7C1wJW8N0zWr4TmJ+Kl5KEjM6zQSua1yNquYkfnVaU0hCU2eJwjFIMcxterUnIqfbeuDRJhGtjVycvEHfrW3H0wiou82WvgJGpkcbfDpc8Lg==)**: press Talk.

```sh
npm install kanti-tts-vue
```

```vue
<script setup>
import { KantiSay } from "kanti-tts-vue"
</script>

<template>
  <KantiSay text="Good morning. This page can talk." />
</template>
```

That is a plain `<button>`. A click reads the text, a second click stops it, and it goes quiet when the component leaves the page. Style it with `class`.

The voice is part of your page: about 250 KB to download, and then it works offline. The words stay in the visitor's browser. There is no account, no API key and no bill per word. It sounds the same in Chrome, Safari, Firefox and Edge, which the voices built into browsers do not.

## Read a whole article

`textOf` collects the headings, paragraphs and lists, and leaves out code blocks and menus.

```vue
<script setup>
import { ref } from "vue"
import { KantiSay, textOf } from "kanti-tts-vue"
const article = ref(null)
</script>

<template>
  <KantiSay :text="() => textOf(article)" label="Listen to this article" />
  <article ref="article"><slot /></article>
</template>
```

## Your own button, and a mouth that moves

```vue
<script setup>
import { ref } from "vue"
import { useKanti } from "kanti-tts-vue"
const mouth = ref(2)
const { toggle, speaking, error } = useKanti({ onLevel: level => mouth.value = 2 + 14 * level })
</script>

<template>
  <svg width="120" viewBox="0 0 120 120">
    <circle cx="60" cy="60" r="56" fill="#ffd166" />
    <circle cx="42" cy="48" r="6" /><circle cx="78" cy="48" r="6" />
    <ellipse cx="60" cy="80" rx="16" :ry="mouth" />
  </svg>
  <button @click="toggle('My mouth moves with the sound.')">{{ speaking ? "Stop" : "Talk" }}</button>
  <p>{{ error?.message }}</p>
</template>
```

| Name | What it does |
|---|---|
| `speak(text)` | Says it. A line that is still playing stops first. Resolves with `true` when it was heard to the end |
| `stop()` | Stops at once |
| `toggle(text)` | Speaks, or stops when it is speaking |
| `speaking` | A ref. `true` from the call to the last word |
| `error` | A ref with the last error, or `null` |

`<KantiSay>` takes `text` (a string or a function), `label` and `stop-label`, and emits `end`, `error` and `level`. Its default slot gets `speaking`, so you can draw the label yourself.

## Good to know

- English only.
- Browsers play sound only after a click, a tap or a key press. Speak the first line from one of those. After that, lines can follow on their own.
- A long text starts after its first sentence. Put an empty line between paragraphs.
- Checked in Vue 3.5 with Vite 8, in development and in a production build.
- If you set a content security policy, allow `worker-src blob:` and `script-src 'wasm-unsafe-eval'`.

## More

- The same voice for [React and Next.js](https://www.npmjs.com/package/kanti-tts-react), [Svelte](https://www.npmjs.com/package/kanti-tts-svelte), [Angular](https://www.npmjs.com/package/kanti-tts-angular), [Solid](https://www.npmjs.com/package/kanti-tts-solid), [Astro](https://www.npmjs.com/package/kanti-tts-astro), [Three.js](https://www.npmjs.com/package/kanti-tts-three), [PixiJS](https://www.npmjs.com/package/kanti-tts-pixi), [Phaser](https://www.npmjs.com/package/kanti-tts-phaser), [PlayCanvas](https://www.npmjs.com/package/kanti-tts-playcanvas), [any page](https://www.npmjs.com/package/kanti-tts-player).
- For phones, games, chips and 20 programming languages: [kanti-sdk](https://github.com/kantiai/kanti-sdk).
- A voice made for your product: [kantiai.com](https://kantiai.com/for-products/?utm_source=npm_vue&utm_medium=listing).

Apache-2.0. The voice comes with the package [kanti-tts](https://www.npmjs.com/package/kanti-tts), which holds its notices.
