"use strict";
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const { spawn } = require("node:child_process");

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

class KantiRaycastEngine {
  constructor(wasmPath) {
    this.sampleRate = SAMPLE_RATE;
    this.defaultSeed = DEFAULT_SEED;
    const resolved = wasmPath || path.join(__dirname, "..", "assets", "kanti.wasm");
    const mod = new WebAssembly.Module(fs.readFileSync(resolved));
    this._chunks = null;
    this._mem = null;
    const self = this;
    const inst = new WebAssembly.Instance(mod, {
      env: {
        on_pcm(ptr, n) {
          if (!self._chunks) return 0;
          const copy = new Int16Array(n);
          copy.set(new Int16Array(self._mem.buffer, ptr, n));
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
        if (rc < 0) throw new Error(`Synthesis failed (${rc})`);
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

  speak(text, seed = DEFAULT_SEED) {
    const wav = this.sayWav(text, seed);
    const tmp = path.join(os.tmpdir(), `kanti-raycast-${Date.now()}.wav`);
    fs.writeFileSync(tmp, wav);
    const [cmd, args] = process.platform === "win32"
      ? ["powershell", ["-NoProfile", "-Command", `(New-Object System.Media.SoundPlayer '${tmp.replace(/'/g, "''")}').PlaySync()`]]
      : ["afplay", [tmp]];
    return new Promise((resolve) => {
      const p = spawn(cmd, args, { stdio: "ignore" });
      p.on("exit", () => { try { fs.unlinkSync(tmp); } catch (_) {} resolve(); });
      p.on("error", () => { try { fs.unlinkSync(tmp); } catch (_) {} resolve(); });
    });
  }
}

module.exports = { KantiRaycastEngine, KantiEmptyTextError, SAMPLE_RATE, DEFAULT_SEED };
