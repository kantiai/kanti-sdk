"use strict";
/**
 * Node for Max script for Ableton Max for Live (node.script kanti-m4l.js).
 * Receives `say <text>` messages from Max/Live, synthesizes 24 kHz mono WAV offline in WebAssembly,
 * writes the clip, and outputs `replace <wavPath>` to load into a Max `buffer~ kanti_voice`.
 */
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");

const SAMPLE_RATE = 24000;
const DEFAULT_SEED = 0x5EED1234;

class KantiEmptyTextError extends Error {
  constructor(msg = "Text to speak must not be empty.") {
    super(msg);
    this.name = "KantiEmptyTextError";
  }
}

function encodeWav(pcm) {
  const dataBytes = pcm.length * 2;
  const buf = Buffer.allocUnsafe(44 + dataBytes);
  buf.write("RIFF", 0, "ascii");
  buf.writeUInt32LE(36 + dataBytes, 4);
  buf.write("WAVEfmt ", 8, "ascii");
  buf.writeUInt32LE(16, 16);
  buf.writeUInt16LE(1, 20);
  buf.writeUInt16LE(1, 22);
  buf.writeUInt32LE(SAMPLE_RATE, 24);
  buf.writeUInt32LE(SAMPLE_RATE * 2, 28);
  buf.writeUInt16LE(2, 32);
  buf.writeUInt16LE(16, 34);
  buf.write("data", 36, "ascii");
  buf.writeUInt32LE(dataBytes, 40);
  for (let i = 0; i < pcm.length; i++) buf.writeInt16LE(pcm[i], 44 + i * 2);
  return buf;
}

class KantiM4LEngine {
  constructor(wasmPath) {
    this.sampleRate = SAMPLE_RATE;
    this.defaultSeed = DEFAULT_SEED;
    const localWasm = path.join(__dirname, "wasm", "kanti.wasm");
    const resolved = wasmPath || (fs.existsSync(localWasm) ? localWasm : path.join(__dirname, "..", "core", "wasm", "build", "kanti.wasm"));
    const bytes = fs.readFileSync(resolved);
    this._chunks = null;
    this._mem = null;
    const self = this;
    const mod = new WebAssembly.Module(bytes);
    const inst = new WebAssembly.Instance(mod, {
      env: {
        on_pcm(ptr, n) {
          if (!self._chunks) return 0;
          const view = new Int16Array(self._mem.buffer, ptr, n);
          const copy = new Int16Array(n);
          copy.set(view);
          self._chunks.push(copy);
          return 0;
        },
      },
    });
    this._exp = inst.exports;
    this._mem = this._exp.memory;
    this._textPtr = this._exp.kanti_text_buf();
    this._textCap = this._exp.kanti_text_cap();
    this._exp.kanti_init();
  }

  say(text, seed = DEFAULT_SEED) {
    if (typeof text !== "string" || !text.trim()) throw new KantiEmptyTextError();
    const enc = new TextEncoder();
    const full = enc.encode(text);
    const parts = [];
    if (full.length <= this._textCap) {
      parts.push(full);
    } else {
      let start = 0;
      while (start < text.length) {
        let end = Math.min(text.length, start + Math.floor(this._textCap / 2));
        while (end < text.length && enc.encode(text.slice(start, end)).length < this._textCap - 4096) {
          end = Math.min(text.length, end + 1024);
        }
        if (end < text.length) {
          const sp = text.lastIndexOf(" ", end);
          if (sp > start) end = sp + 1;
        }
        const b = enc.encode(text.slice(start, end));
        if (b.length) parts.push(b);
        start = end;
      }
    }
    this._chunks = [];
    try {
      for (const bytes of parts) {
        new Uint8Array(this._mem.buffer, this._textPtr, bytes.length).set(bytes);
        const rc = this._exp.kanti_say(bytes.length, seed >>> 0);
        if (rc === -2) throw new KantiEmptyTextError();
        if (rc < 0) throw new Error(`Kanti synthesis failed (${rc})`);
      }
      let total = 0;
      for (const c of this._chunks) total += c.length;
      const out = new Int16Array(total);
      let off = 0;
      for (const c of this._chunks) { out.set(c, off); off += c.length; }
      return out;
    } finally {
      this._chunks = null;
    }
  }

  sayWav(text, seed = DEFAULT_SEED) {
    return encodeWav(this.say(text, seed));
  }
}

// Register Max for Live handlers when running inside Node for Max
try {
  const maxApi = require("max-api");
  const engine = new KantiM4LEngine();
  let counter = 0;
  maxApi.addHandler("say", (...words) => {
    const line = words.join(" ").trim();
    if (!line) return;
    try {
      const wav = engine.sayWav(line);
      const outPath = path.join(os.tmpdir(), `kanti-m4l-${++counter}.wav`);
      fs.writeFileSync(outPath, wav);
      maxApi.outlet("replace", outPath);
      maxApi.outlet("duration_ms", Math.round(((wav.length - 44) / 2 / SAMPLE_RATE) * 1000));
    } catch (err) {
      maxApi.post(`Kanti Tiny error: ${err.message}`, maxApi.POST_LEVELS.ERROR);
    }
  });
} catch (_) {
  // Running outside Max (e.g. CLI or test)
}

module.exports = { KantiM4LEngine, KantiEmptyTextError, SAMPLE_RATE, DEFAULT_SEED, encodeWav };
