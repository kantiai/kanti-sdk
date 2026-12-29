#!/usr/bin/env node
"use strict";
const fs = require("node:fs");
const path = require("node:path");

const dir = __dirname;
const repoRoot = path.resolve(dir, "..");
fs.mkdirSync(path.join(dir, "wasm"), { recursive: true });
fs.copyFileSync(require("../core/wasm/find.js"), path.join(dir, "wasm/kanti.wasm"));
fs.copyFileSync(path.join(repoRoot, "assets/mark.svg"), path.join(dir, "nodes/KantiTts/kanti.svg"));
for (const legal of ["LICENSE", "NOTICE", "CMUDICT-LICENSE"]) {
  fs.copyFileSync(path.join(repoRoot, legal), path.join(dir, legal));
}
console.log("Prepared n8n-nodes-kanti-tts package");
