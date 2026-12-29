#!/usr/bin/env node
"use strict";
const fs = require("node:fs");
const path = require("node:path");

const dir = __dirname;
const repoRoot = path.resolve(dir, "..");
fs.mkdirSync(path.join(dir, "assets"), { recursive: true });
fs.copyFileSync(require("../core/wasm/find.js"), path.join(dir, "assets/kanti.wasm"));
fs.copyFileSync(path.join(repoRoot, "assets/icons/icon-512.png"), path.join(dir, "assets/icon.png"));
for (const legal of ["LICENSE", "NOTICE", "CMUDICT-LICENSE"]) {
  fs.copyFileSync(path.join(repoRoot, legal), path.join(dir, legal));
}
console.log("Prepared raycast extension assets (512x512 icon + kanti.wasm)");
