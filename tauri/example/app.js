import {invoke} from "@tauri-apps/api/core"
import {speak, stop} from "tauri-plugin-kanti-tts-api"

const $ = selector => document.querySelector(selector)
const say = message => { $("output").value = message }

$("#now").onclick = async () => {
  say("Speaking")
  try { say(await speak($("#text").value) ? "Done" : "Stopped") }
  catch (error) { say(error) }
}
$("#stop").onclick = () => stop()

// This one runs in Rust, so it speaks while the window is hidden.
$("#remind").onclick = async () => {
  try {
    await invoke("remind", {text: $("#text").value, seconds: 10})
    say("I will tell you in ten seconds. You can hide the window.")
  } catch (error) { say(error) }
}
