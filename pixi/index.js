import {createVoice} from "kanti-tts-player"

export function voiceFor(container, {onSpeaking, onLevel} = {}) {
  const voice = createVoice({
    onSpeaking(speaking) {
      container.emit("speaking", speaking)
      onSpeaking?.(speaking)
    },
    onLevel(level) {
      container.emit("loudness", level)
      onLevel?.(level)
    }
  })
  container.once("destroyed", voice.stop)
  container.on("removed", voice.stop)
  return voice
}
