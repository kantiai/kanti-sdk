import "./KantiTiny.js"

const Kanti = globalThis.Kanti
export const {say, wav, attach, sampleRate} = Kanti
export default Kanti

/** A voice for one scene. The scene gets a "loudness" event, and the voice stops when the scene shuts down. */
export const forScene = scene => Kanti.forScene(scene)
