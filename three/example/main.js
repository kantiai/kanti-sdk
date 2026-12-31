import * as THREE from "three"
import {KantiVoice} from "kanti-tts-three"

const canvas = document.querySelector("canvas"), text = document.querySelector("input"), result = document.querySelector("output")
const renderer = new THREE.WebGLRenderer({canvas, antialias: true})
renderer.setSize(canvas.clientWidth, canvas.clientHeight, false)
const scene = new THREE.Scene()
scene.background = new THREE.Color(0x101a2e)
const camera = new THREE.PerspectiveCamera(38, canvas.clientWidth / canvas.clientHeight, 0.1, 50)
camera.position.z = 6
const listener = new THREE.AudioListener()
camera.add(listener)
scene.add(camera, new THREE.HemisphereLight(0xffffff, 0x4c62a8, 2.2))
const light = new THREE.DirectionalLight(0xfff1d9, 3)
light.position.set(-3, 4, 5)
scene.add(light)

const sphere = new THREE.SphereGeometry(1, 48, 32)
function robot(x, colour) {
  const head = new THREE.Group()
  head.position.x = x
  function part(color, position, scale, glow = 0) {
    const mesh = new THREE.Mesh(sphere, new THREE.MeshStandardMaterial({color, roughness: 0.35, emissive: color, emissiveIntensity: glow}))
    mesh.position.set(...position)
    mesh.scale.set(...scale)
    head.add(mesh)
    return mesh
  }
  part(colour, [0, 0, 0], [0.84, 0.7, 0.65])
  part(0x142740, [0, 0, 0.43], [0.69, 0.51, 0.31])
  for (const side of [-1, 1]) {
    part(0xffa84b, [side * 0.83, 0, 0], [0.16, 0.27, 0.23])
    part(0xadffdc, [side * 0.245, 0.09, 0.737], [0.069, 0.106, 0.045], 0.6)
  }
  const mouth = part(0xadffdc, [0, -0.2, 0.728], [0.16, 0.02, 0.038], 0.6)
  scene.add(head)

  const voice = new KantiVoice(listener)   // the sound comes from this head
  head.add(voice)
  return {head, mouth, voice}
}
const left = robot(-1.35, 0x97c4ff), right = robot(1.35, 0xffb3a7)

const say = document.querySelector(".say")
say.onclick = async () => {
  result.value = ""
  if (left.voice.speaking) return left.voice.stop()
  const line = left.voice.speak(text.value)
  say.textContent = "Stop"
  try { await line }
  catch (error) { result.value = error.message }
  say.textContent = "Speak"
}
document.querySelector(".both").onclick = async () => {
  try {
    if (await left.voice.speak("Do you hear me on your left?")) await right.voice.speak("Yes. And I am on your right.")
  } catch (error) { result.value = error.message }
}
document.querySelector(".remove").onclick = () => left.head.remove(left.voice)

renderer.setAnimationLoop(time => {
  for (const {head, mouth, voice} of [left, right]) {
    head.position.y = 0.05 * Math.sin(time / 430 + head.position.x)
    head.rotation.y = -0.2 * Math.sign(head.position.x) + 0.08 * Math.sin(time / 800)
    mouth.scale.y = 0.02 + 0.13 * voice.level
  }
  renderer.render(scene, camera)
})
