import {PositionalAudio} from "three"
import {createVoice} from "kanti-tts-player"

export class KantiVoice extends PositionalAudio {
  #voice

  constructor(listener, {onSpeaking, onLevel} = {}) {
    super(listener)
    const input = this.context.createGain()
    // Three.js then moves the sound with the object and applies volume and filters.
    this.setNodeSource(input)
    this.#voice = createVoice({onSpeaking, onLevel, output: input})
    this.addEventListener("removed", () => this.stop())
  }

  speak(text, seed) { return this.#voice.speak(text, seed) }
  toggle(text, seed) { return this.#voice.toggle(text, seed) }
  stop() {
    this.#voice.stop()
    return this
  }
  get speaking() { return this.#voice.speaking }
  get level() { return this.#voice.level }
}
