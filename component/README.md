# A button that talks, in plain HTML

![A face reads a line aloud](../npm/picture.svg)

Two lines, no build step and no framework. **[Hear the voice](https://kantiai.com/?utm_source=github_component&utm_medium=listing)**.

```html
<script type="module" src="https://cdn.jsdelivr.net/npm/kanti-tts@1.0.4/element.js"></script>
<kanti-say label="Read aloud" text="Hello there."></kanti-say>
```

With a bundler: `npm install kanti-tts` and `import "kanti-tts/element"`.

| Attribute, event, part | What it does |
|---|---|
| `text` | What to say. You can also put it between the tags |
| `label` | The text on the button. Default: Speak |
| `speed` | From 0.5, half as fast, to 2, twice as fast. Default: 1 |
| `seed` | A number. The same number always gives the same reading |
| `disabled` | Turns the button off |
| `kanti-end` | Sent after the last word |
| `kanti-error` | Sent when something went wrong. `event.detail` holds the error |
| `::part(button)`, `::part(status)` | For your CSS |

For a stop button and long texts use a [framework package](https://www.npmjs.com/package/kanti-tts-react) or [kanti-tts-player](https://www.npmjs.com/package/kanti-tts-player).

Run the example: `npm install && npm run build` in `example`.
