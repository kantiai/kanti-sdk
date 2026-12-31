import {invoke} from "@tauri-apps/api/core"

export const speak = (text, seed) => invoke("plugin:kanti-tts|speak", {text, seed})
export const stop = () => invoke("plugin:kanti-tts|stop")
export const setVolume = volume => invoke("plugin:kanti-tts|set_volume", {volume})
export const wav = async (text, seed) => new Uint8Array(await invoke("plugin:kanti-tts|wav", {text, seed}))
