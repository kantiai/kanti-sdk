// Draws picture.svg for the package pages. The wave and the mouth come from the real voice.
// node vanilla/picture.mjs
import {writeFileSync} from "node:fs"
import {say} from "kanti-tts"

const cards = {
  npm: ["A voice in 254 KB.", "Text to speech for the browser, Node, Deno and Bun.", "await speak(\"Good morning.\")"],
  vanilla: ["Your web page can talk.", "One line of JavaScript. Speak, stop, and a mouth that moves.", "voice.speak(\"Hello there.\")"],
  react: ["Your React app reads aloud.", "One button or one hook. Next.js too.", "<KantiSay text={post.body} />"],
  vue: ["Your Vue app reads aloud.", "One button or one composable.", "<KantiSay :text=\"post.body\" />"],
  svelte: ["Your Svelte app reads aloud.", "One button or one function. SvelteKit too.", "<KantiSay text={post.body} />"],
  solid: ["Your Solid app reads aloud.", "One button or one function. Solid 1 and 2.", "<KantiSay text={post.body} />"],
  angular: ["Your Angular app reads aloud.", "One component, or one function with signals.", "<kanti-say [text]=\"post.body\" />"],
  astro: ["A Listen button for every post.", "One line in your layout. The page reads itself.", "<KantiSay />"],
  tauri: ["Your Tauri app speaks.", "From Rust or JavaScript. No click, and no server.", "app.kanti().speak(\"Your tea is ready.\");"]
}
const line = "No server. No key. Just press the button."
const pcm = await say(line), seconds = pcm.length / 24000
const loud = (from, to) => {
  let sum = 0
  for (let i = from; i < to; i++) sum += (pcm[i] / 32768) ** 2
  return Math.min(1, 6 * Math.sqrt(sum / (to - from)))
}
const row = count => Array.from({length: count}, (_, i) => loud(Math.floor(i * pcm.length / count), Math.floor((i + 1) * pcm.length / count)))
const total = seconds + 1.2                       // a short rest before it starts again
const part = seconds / total
const mouth = row(Math.round(seconds * 12)), bars = row(70)
const times = [...mouth.map((_, i) => (part * i / mouth.length).toFixed(3)), part.toFixed(3), "1"].join(";")
const open = [...mouth.map(l => (2 + 15 * l).toFixed(1)), "2", "2"].join(";")
const safe = text => text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
const wave = bars.map((l, i) => { const h = 4 + 40 * l; return `M${250 + i * 7} ${(196 - h / 2).toFixed(1)}v${h.toFixed(1)}` }).join("")

for (const [folder, [title, more, code]] of Object.entries(cards)) {
  writeFileSync(new URL(`../${folder}/picture.svg`, import.meta.url), `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 800 290" width="800" height="290" role="img" aria-label="${safe(title)}">
<style>text{font-family:system-ui,-apple-system,"Segoe UI",Roboto,sans-serif;fill:#fff}.c{font-family:ui-monospace,Menlo,Consolas,monospace;fill:#ffd166}path{fill:none;stroke-width:4;stroke-linecap:round}</style>
<rect width="800" height="290" rx="20" fill="#141b2d"/>
<circle cx="124" cy="136" r="76" fill="#ffd166"/><circle cx="99" cy="120" r="8" fill="#141b2d"/><circle cx="149" cy="120" r="8" fill="#141b2d"/>
<ellipse cx="124" cy="163" rx="22" ry="7" fill="#141b2d"><animate attributeName="ry" dur="${total.toFixed(2)}s" repeatCount="indefinite" keyTimes="${times}" values="${open}"/></ellipse>
<text x="248" y="70" font-size="34" font-weight="700">${safe(title)}</text>
<text x="248" y="102" font-size="18" opacity=".8">${safe(more)}</text>
<text x="248" y="142" font-size="19" class="c">${safe(code)}</text>
<path d="${wave}" stroke="#44506e"/>
<clipPath id="p"><rect x="240" y="150" width="500" height="92"><animate attributeName="width" dur="${total.toFixed(2)}s" repeatCount="indefinite" keyTimes="0;${part.toFixed(3)};1" values="0;500;500"/></rect></clipPath>
<path d="${wave}" stroke="#7ce0c3" clip-path="url(#p)"/>
<text x="248" y="258" font-size="16" opacity=".8">“${line}”</text>
</svg>
`)
}
console.log("drawn", seconds.toFixed(2), "s")
