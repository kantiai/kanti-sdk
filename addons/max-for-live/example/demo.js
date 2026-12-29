"use strict";
const fs = require("node:fs");
const path = require("node:path");
const { KantiM4LEngine } = require("../kanti-m4l");

const engine = new KantiM4LEngine();
const wav = engine.sayWav("One, two, three, four.");
const out = path.join(__dirname, "m4l-cue.wav");
fs.writeFileSync(out, wav);
console.log(`Wrote ${out} (${wav.length} bytes)`);
