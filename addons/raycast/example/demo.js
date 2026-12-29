"use strict";
const fs = require("node:fs");
const path = require("node:path");
const { KantiRaycastEngine } = require("../src/kanti");

const kanti = new KantiRaycastEngine();
const wav = kanti.sayWav("Ready from Raycast.");
const out = path.join(__dirname, "raycast-demo.wav");
fs.writeFileSync(out, wav);
console.log(`Wrote ${out} (${wav.length} bytes)`);
