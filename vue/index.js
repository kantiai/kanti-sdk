import {defineComponent, getCurrentInstance, getCurrentScope, h, onScopeDispose, shallowRef} from "vue"
import {createVoice} from "kanti-tts-player"
export {textOf} from "kanti-tts-player"

export function useKanti({onLevel} = {}) {
  const speaking = shallowRef(false)
  const error = shallowRef(null)
  const voice = createVoice({onSpeaking: value => speaking.value = value, onLevel})
  if (getCurrentScope()) onScopeDispose(voice.stop)

  async function speak(text, seed) {
    error.value = null
    try { return await voice.speak(text, seed) }
    catch (e) { error.value = e; return false }
  }
  async function toggle(text, seed) {
    if (!voice.speaking) return speak(text, seed)
    voice.stop()
    return false
  }
  return {speak, stop: voice.stop, toggle, speaking, error}
}

export const KantiSay = defineComponent({
  name: "KantiSay",
  props: {
    text: {type: [String, Function], required: true},
    seed: Number,
    label: {type: String, default: "Listen"},
    stopLabel: {type: String, default: "Stop"}
  },
  emits: ["end", "error", "level"],
  setup(props, {emit, slots}) {
    const self = getCurrentInstance()
    const {toggle, speaking, error} = useKanti({onLevel: level => emit("level", level)})
    async function click() {
      const line = typeof props.text === "function" ? props.text() : props.text
      if (await toggle(line, props.seed)) emit("end")
      else if (error.value) {
        if (self.vnode.props?.onError) emit("error", error.value)
        else console.error(error.value)
      }
    }
    return () => h("button", {type: "button", "data-speaking": speaking.value || undefined, onClick: click},
      slots.default?.({speaking: speaking.value}) ?? (speaking.value ? props.stopLabel : props.label))
  }
})
