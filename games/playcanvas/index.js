import "./KantiTiny.js"

const Kanti = globalThis.Kanti
export const {say, wav, attach, sampleRate} = Kanti
export default Kanti

/** A voice for one entity. The entity fires "loudness", and the voice stops when the entity is destroyed. */
export function forEntity(entity) {
  const voice = Kanti.attach(level => entity.fire("loudness", level))
  entity.once("destroy", voice.stop)
  return voice
}
