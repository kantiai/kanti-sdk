"use strict";
const fs = require("node:fs");
const path = require("node:path");

const html = fs.readFileSync(path.join(__dirname, "../dist/Sidebar.html"), "utf8");
const m = html.match(/const KANTI_WASM_B64 = "([^"]+)"/);
console.log(`Embedded WASM base64 length in Sidebar.html: ${m ? m[1].length : 0}`);
