"use strict";
// Path of kanti.wasm: a fresh ./core/wasm/build.sh result if there is one, or the copy in the repository.
const fs = require("node:fs");
const path = require("node:path");
const built = path.join(__dirname, "build/kanti.wasm");
module.exports = fs.existsSync(built) ? built : path.join(__dirname, "../../vscode/wasm/kanti.wasm");
