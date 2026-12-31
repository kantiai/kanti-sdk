import {createSignal, onCleanup} from "solid-js"
import {createVoice} from "kanti-tts-player"
export {textOf} from "kanti-tts-player"

export function createKanti(options = {}) {
  const [speaking, setSpeaking] = createSignal(false)
  const [error, setError] = createSignal(null)
  // Solid 2 warns when a signal is written while its component goes away.
  let gone = false
  const voice = createVoice({
    onSpeaking: value => { if (!gone) setSpeaking(value) },
    onLevel: level => { if (!gone) options.onLevel?.(level) }
  })
  onCleanup(() => {
    gone = true
    voice.stop()
  })

  async function speak(text, seed) {
    setError(null)
    try { return await voice.speak(text, seed) }
    catch (e) { setError(() => e); return false }
  }
  async function toggle(text, seed) {
    if (!voice.speaking) return speak(text, seed)
    voice.stop()
    return false
  }
  return {speak, stop: voice.stop, toggle, speaking, error}
}

export function KantiSay(props) {
  const kanti = createKanti({onLevel: level => props.onLevel?.(level)})
  async function click() {
    const text = props.text, line = typeof text === "function" ? text() : text
    if (await kanti.toggle(line, props.seed)) return props.onEnd?.()
    const error = kanti.error()
    if (error) (props.onError ?? console.error)(error)
  }
  return <button type="button" id={props.id} class={props.class} title={props.title} disabled={props.disabled}
    data-speaking={kanti.speaking() ? "true" : undefined} onClick={click}>
    {kanti.speaking() ? props.stopLabel ?? "Stop" : props.children ?? "Listen"}
  </button>
}
