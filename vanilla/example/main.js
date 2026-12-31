import {createVoice} from "kanti-tts-player"

const text = document.querySelector("input")
const say = document.querySelector(".say")
const result = document.querySelector("output")
const voice = createVoice({
  onSpeaking: speaking => say.textContent = speaking ? "Stop" : "Speak",
  onLevel: level => document.querySelector("meter").value = level
})

say.onclick = async () => {
  result.value = ""
  try { await voice.toggle(text.value) }
  catch (error) { result.value = error.message }
}
document.querySelector(".remove").onclick = () => {
  voice.stop()
  say.remove()
}
