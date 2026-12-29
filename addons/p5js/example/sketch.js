import { loadKanti } from "../p5.kanti.js";

let kanti = null;

window.setup = async function setup() {
  createCanvas(640, 360);
  kanti = await loadKanti("../../core/wasm/build/kanti.wasm");
};

window.draw = function draw() {
  background(17, 24, 39);
  const level = kanti ? kanti.getLevel() : 0;
  fill(52, 211, 153);
  noStroke();
  circle(width / 2, height / 2, 60 + level * 180);
};

window.mousePressed = function mousePressed() {
  if (kanti) kanti.speak("Hello from p5.js with Kanti Tiny.");
};
