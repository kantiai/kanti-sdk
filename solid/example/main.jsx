import {createSignal, Show} from "solid-js"
import {render} from "@solidjs/web"
import {KantiSay, createKanti} from "kanti-tts-solid"

function Reader() {
  const [text, setText] = createSignal("Hello there.")
  const [shown, setShown] = createSignal(true)
  const [mouth, setMouth] = createSignal(2)
  const face = createKanti({onLevel: level => setMouth(2 + 14 * level)})
  return <>
    <label>Text <input value={text()} onInput={e => setText(e.currentTarget.value)} /></label>
    <Show when={shown()}><KantiSay class="say" text={text()}>Speak</KantiSay></Show>
    <button class="remove" onClick={() => setShown(false)}>Remove</button>
    <p>
      <svg width="120" height="120" viewBox="0 0 120 120">
        <circle cx="60" cy="60" r="56" fill="#ffd166" />
        <circle cx="42" cy="48" r="6" /><circle cx="78" cy="48" r="6" />
        <ellipse cx="60" cy="80" rx="16" ry={mouth()} />
      </svg>
      <button onClick={() => face.toggle("My mouth moves with the sound.")}>{face.speaking() ? "Stop" : "Talk"}</button>
      <output>{face.error()?.message}</output>
    </p>
  </>
}
render(() => <Reader />, document.querySelector("main"))
