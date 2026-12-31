# Your Angular app reads aloud

![A face reads a line aloud, next to the code kanti-say text](https://cdn.jsdelivr.net/npm/kanti-tts-angular@1/picture.svg)

One component, or one function with signals, for Angular 20 and newer. **[Hear the voice](https://kantiai.com/?utm_source=npm_angular&utm_medium=listing)**: type a line and listen.

```sh
npm install kanti-tts-angular
```

```ts
import { Component } from "@angular/core"
import { KantiSay } from "kanti-tts-angular"

@Component({
  selector: "app-root",
  imports: [KantiSay],
  template: `<kanti-say text="Good morning. This page can talk." />`
})
export class App {}
```

It draws a plain `<button>`. A click reads the text, a second click stops it, and it goes quiet when the component leaves the page. Style it with `kanti-say button` in your global styles.

The voice is part of your page: about 250 KB to download, and then it works offline. The words stay in the visitor's browser. There is no account, no API key and no bill per word. It sounds the same in Chrome, Safari, Firefox and Edge, which the voices built into browsers do not.

## Read a whole article

`textOf` collects the headings, paragraphs and lists, and leaves out code blocks and menus.

```ts
import { Component } from "@angular/core"
import { KantiSay, textOf } from "kanti-tts-angular"

@Component({
  selector: "app-article",
  imports: [KantiSay],
  template: `
    <kanti-say label="Listen to this article" [text]="words(article)" />
    <article #article><ng-content /></article>`
})
export class Article {
  words = (article: HTMLElement) => () => textOf(article)
}
```

## Your own button, and a mouth that moves

```ts
import { Component, signal } from "@angular/core"
import { injectKanti } from "kanti-tts-angular"

@Component({
  selector: "app-face",
  template: `
    <svg width="120" viewBox="0 0 120 120">
      <circle cx="60" cy="60" r="56" fill="#ffd166" />
      <circle cx="42" cy="48" r="6" /><circle cx="78" cy="48" r="6" />
      <ellipse cx="60" cy="80" rx="16" [attr.ry]="mouth()" />
    </svg>
    <button (click)="kanti.toggle('My mouth moves with the sound.')">{{ kanti.speaking() ? 'Stop' : 'Talk' }}</button>
    <p>{{ kanti.error()?.message }}</p>`
})
export class Face {
  mouth = signal(2)
  kanti = injectKanti({ onLevel: level => this.mouth.set(2 + 14 * level) })
}
```

| Name | What it does |
|---|---|
| `speak(text)` | Says it. A line that is still playing stops first. Resolves with `true` when it was heard to the end |
| `stop()` | Stops at once |
| `toggle(text)` | Speaks, or stops when it is speaking |
| `speaking` | A signal. `true` from the call to the last word |
| `error` | A signal with the last error, or `null` |

`<kanti-say>` has the inputs `text` (a string or a function), `label`, `stopLabel` and `disabled`, and the outputs `ended`, `failed` and `level`.

## Good to know

- English only.
- Browsers play sound only after a click, a tap or a key press. Speak the first line from one of those. After that, lines can follow on their own.
- A long text starts after its first sentence. Put an empty line between paragraphs.
- Checked in Angular 22 with the Angular CLI and prerendering.
- If you set a content security policy, allow `worker-src blob:` and `script-src 'wasm-unsafe-eval'`.

## More

- The same voice for [React and Next.js](https://www.npmjs.com/package/kanti-tts-react), [Vue](https://www.npmjs.com/package/kanti-tts-vue), [Svelte](https://www.npmjs.com/package/kanti-tts-svelte), [Solid](https://www.npmjs.com/package/kanti-tts-solid), [Astro](https://www.npmjs.com/package/kanti-tts-astro), [Three.js](https://www.npmjs.com/package/kanti-tts-three), [PixiJS](https://www.npmjs.com/package/kanti-tts-pixi), [Phaser](https://www.npmjs.com/package/kanti-tts-phaser), [PlayCanvas](https://www.npmjs.com/package/kanti-tts-playcanvas), [any page](https://www.npmjs.com/package/kanti-tts-player).
- For phones, games, chips and 20 programming languages: [kanti-sdk](https://github.com/kantiai/kanti-sdk).
- A voice made for your product: [kantiai.com](https://kantiai.com/for-products/?utm_source=npm_angular&utm_medium=listing).

Apache-2.0. The voice comes with the package [kanti-tts](https://www.npmjs.com/package/kanti-tts), which holds its notices.
