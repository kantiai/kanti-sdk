"use strict";

const fs = require("node:fs");
const { parentPort, workerData } = require("node:worker_threads");

// Two builds of the same voice. The faster one needs vector instructions, and this asks for them.
const FAST = WebAssembly.validate(new Uint8Array([0,97,115,109,1,0,0,0,1,7,1,96,2,123,123,1,123,3,2,1,0,10,11,1,9,0,32,0,32,1,253,186,1,11]));
const wasmBytes = fs.readFileSync(FAST ? workerData.wasmPath.replace(/kanti\.wasm$/, "kanti-simd.wasm") : workerData.wasmPath);
let exportsRef = null;
let memoryRef = null;
let textPtr = 0;
let textCap = 0;
let activeId = null;

const imports = {
  env: {
    on_pcm(ptr, n) {
      if (activeId === null) return 1;
      const view = new Int16Array(memoryRef.buffer, ptr, n);
      const copy = new Int16Array(n);
      copy.set(view);
      parentPort.postMessage(
        { id: activeId, type: "chunk", buffer: copy.buffer },
        [copy.buffer]
      );
      return 0;
    },
  },
};

const mod = new WebAssembly.Module(wasmBytes);
const instance = new WebAssembly.Instance(mod, imports);
exportsRef = instance.exports;
memoryRef = exportsRef.memory;
textPtr = exportsRef.kanti_text_buf();
textCap = exportsRef.kanti_text_cap();
exportsRef.kanti_init();

const encoder = new TextEncoder();

function splitUtf8Chunks(text, maxBytes) {
  const full = encoder.encode(text);
  if (full.length <= maxBytes) return [full];
  const out = [];
  let start = 0;
  while (start < text.length) {
    let end = Math.min(text.length, start + Math.floor(maxBytes / 2));
    while (end < text.length && encoder.encode(text.slice(start, end)).length < maxBytes - 4096) {
      end = Math.min(text.length, end + 1024);
    }
    if (end < text.length) {
      let cut = -1;
      for (let i = end; i > start + Math.floor((end - start) / 2); i--) {
        const ch = text[i - 1];
        if ((ch === "." || ch === "?" || ch === "!" || ch === "\n") && (i === text.length || text[i] <= " ")) {
          cut = i;
          break;
        }
      }
      if (cut < 0) {
        const sp = text.lastIndexOf(" ", end);
        if (sp > start) cut = sp + 1;
      }
      if (cut > start) end = cut;
    }
    const bytes = encoder.encode(text.slice(start, end));
    if (bytes.length > 0) out.push(bytes);
    start = end;
  }
  return out;
}

parentPort.on("message", ({ id, text, seed }) => {
  if (typeof text !== "string" || text.trim().length === 0) {
    parentPort.postMessage({
      id,
      type: "error",
      code: "KANTI_EMPTY_TEXT",
      message: "Text to speak must not be empty.",
    });
    return;
  }
  activeId = id;
  let totalSamples = 0;
  try {
    const chunks = splitUtf8Chunks(text, textCap);
    for (const bytes of chunks) {
      const dst = new Uint8Array(memoryRef.buffer, textPtr, bytes.length);
      dst.set(bytes);
      const rc = exportsRef.kanti_say(bytes.length, seed >>> 0);
      if (rc === -2) {
        parentPort.postMessage({
          id,
          type: "error",
          code: "KANTI_EMPTY_TEXT",
          message: "Text to speak must not be empty.",
        });
        return;
      }
      if (rc < 0) {
        parentPort.postMessage({
          id,
          type: "error",
          code: "KANTI_SYNTHESIS_ERROR",
          message: "Kanti Tiny could not synthesize the provided text.",
        });
        return;
      }
      totalSamples += rc;
    }
    parentPort.postMessage({ id, type: "done", totalSamples });
  } catch (err) {
    parentPort.postMessage({
      id,
      type: "error",
      code: "KANTI_SYNTHESIS_ERROR",
      message: err && err.message ? err.message : String(err),
    });
  } finally {
    activeId = null;
  }
});
