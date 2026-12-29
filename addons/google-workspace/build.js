#!/usr/bin/env node
"use strict";
const fs = require("node:fs");
const path = require("node:path");

const dir = __dirname;
const repoRoot = path.resolve(dir, "..");
const wasmB64 = fs.readFileSync(require("../core/wasm/find.js")).toString("base64");

fs.mkdirSync(path.join(dir, "dist"), { recursive: true });
fs.copyFileSync(path.join(dir, "src/appsscript.json"), path.join(dir, "dist/appsscript.json"));
fs.copyFileSync(path.join(dir, "src/Code.gs"), path.join(dir, "dist/Code.gs"));
const sidebar = fs.readFileSync(path.join(dir, "src/Sidebar.html"), "utf8").replace("__KANTI_WASM_B64__", wasmB64);
fs.writeFileSync(path.join(dir, "dist/Sidebar.html"), sidebar, "utf8");
for (const legal of ["LICENSE", "NOTICE", "CMUDICT-LICENSE"]) {
  fs.copyFileSync(path.join(repoRoot, legal), path.join(dir, "dist", legal));
}
console.log(`Built google-workspace/dist/Sidebar.html (${fs.statSync(path.join(dir, "dist/Sidebar.html")).size} bytes)`);
