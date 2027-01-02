"use strict";
// Path of kanti-simd.wasm, the faster file of the same voice. It lies beside kanti.wasm.
module.exports = require("./find.js").replace(/kanti\.wasm$/, "kanti-simd.wasm");
