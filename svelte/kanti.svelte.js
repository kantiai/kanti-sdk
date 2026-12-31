import {onDestroy} from "svelte"
import {createVoice} from "kanti-tts-player"

export function createKanti({onLevel} = {}) {
  let speaking = $state(false)
  let error = $state.raw(null)
  const voice = createVoice({onSpeaking: value => speaking = value, onLevel})
  onDestroy(voice.stop)

  async function speak(text, seed) {
    error = null
    try { return await voice.speak(text, seed) }
    catch (e) { error = e; return false }
  }
  async function toggle(text, seed) {
    if (!voice.speaking) return speak(text, seed)
    voice.stop()
    return false
  }
  return {
    speak, stop: voice.stop, toggle,
    get speaking() { return speaking },
    get error() { return error }
  }
}
