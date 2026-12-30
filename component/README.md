# Kanti Tiny button

Install with `npm install kanti-tts` and import `"kanti-tts/element"`, or load it directly.

```html
<script type="module" src="https://cdn.jsdelivr.net/npm/kanti-tts@1.0.1/element.js"></script>
<kanti-say label="Read aloud" text="Hello there."></kanti-say>
<script>
  document.querySelector("kanti-say").addEventListener("kanti-error", e => console.log(e.detail))
</script>
```

Use `text` or put a sentence between the tags. Set `seed` for a repeatable reading. The button disables itself while speaking. It emits `kanti-end` after playback. Set `disabled` to keep it off. Style `::part(button)` and `::part(status)` with CSS.

To build the example from source run `npm install` and `npm run build` in `example`.
