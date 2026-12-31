import {Application, Container, Graphics} from "pixi.js"
import {voiceFor} from "kanti-tts-pixi"

const app = new Application()
await app.init({canvas: document.querySelector("canvas"), width: 720, height: 360, preference: "webgl", antialias: true, background: 0x16324a})

const fern = new Container()
fern.position.set(360, 200)
const ground = new Graphics().ellipse(360, 326, 170, 18).fill(0x0f2438)
const leaves = new Graphics()
leaves.moveTo(0, -80).quadraticCurveTo(-104, -70, -96, -158).quadraticCurveTo(-8, -158, 0, -80).fill(0x57c89d)
leaves.moveTo(0, -78).quadraticCurveTo(-8, -187, 101, -173).quadraticCurveTo(88, -90, 0, -78).fill(0xb0ef7d)
const body = new Graphics().roundRect(-125, -98, 250, 198, 83).fill(0xffdf99)
for (const side of [-1, 1]) {
  body.ellipse(side * 48, -11, 11, 16).fill(0x34254c)
  body.ellipse(side * 78, 18, 17, 9).fill(0xf38a77)
}
const mouth = new Graphics().ellipse(0, 0, 20, 6).fill(0x442049)
mouth.y = 30
fern.addChild(leaves, body, mouth)
app.stage.addChild(ground, fern)

const voice = voiceFor(fern)
fern.on("loudness", level => mouth.scale.y = 1 + 5 * level)

const say = document.querySelector(".say"), result = document.querySelector("output")
fern.on("speaking", speaking => say.textContent = speaking ? "Stop" : "Speak")
say.onclick = async () => {
  result.value = ""
  try { await voice.toggle(document.querySelector("input").value) }
  catch (error) { result.value = error.message }
}
document.querySelector(".remove").onclick = () => fern.destroy({children: true})

app.ticker.add(({lastTime}) => {
  fern.rotation = 0.04 * Math.sin(lastTime / 400)
  leaves.rotation = 0.06 * Math.sin(lastTime / 260)
})
