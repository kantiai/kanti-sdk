"use strict";
const fs = require("node:fs");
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

let cached = null;
function getEngine() {
  if (cached) return cached;
  const wasmPath = path.join(__dirname, "..", "..", "wasm", "kanti.wasm");
  const mod = new WebAssembly.Module(fs.readFileSync(wasmPath));
  let chunks = null;
  let mem = null;
  const inst = new WebAssembly.Instance(mod, {
    env: {
      on_pcm(ptr, n) {
        if (!chunks) return 0;
        const copy = new Int16Array(n);
        copy.set(new Int16Array(mem.buffer, ptr, n));
        chunks.push(copy);
        return 0;
      },
    },
  });
  const exp = inst.exports;
  mem = exp.memory;
  const textPtr = exp.kanti_text_buf();
  const textCap = exp.kanti_text_cap();
  exp.kanti_init();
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
        const sp = text.lastIndexOf(" ", end);
        if (sp > start) end = sp + 1;
      }
      const bytes = encoder.encode(text.slice(start, end));
      if (bytes.length > 0) out.push(bytes);
      start = end;
    }
    return out;
  }

  cached = {
    say(text, seed = DEFAULT_SEED) {
      if (typeof text !== "string" || !text.trim()) throw new KantiEmptyTextError();
      const parts = splitUtf8Chunks(text, textCap);
      chunks = [];
      try {
        for (const enc of parts) {
          new Uint8Array(mem.buffer, textPtr, enc.length).set(enc);
          const rc = exp.kanti_say(enc.length, seed >>> 0);
          if (rc === -2) throw new KantiEmptyTextError();
          if (rc < 0) throw new Error(`Kanti synthesis failed (${rc})`);
        }
        let total = 0;
        for (const c of chunks) total += c.length;
        const out = new Int16Array(total);
        let off = 0;
        for (const c of chunks) { out.set(c, off); off += c.length; }
        return out;
      } finally {
        chunks = null;
      }
    },
    sayWav(text, seed = DEFAULT_SEED) {
      return encodeWav(this.say(text, seed));
    },
  };
  return cached;
}

class KantiTts {
  constructor() {
    this.description = {
      displayName: "Kanti Tiny TTS",
      name: "kantiTts",
      icon: "file:kanti.svg",
      group: ["transform"],
      version: 1,
      description: "English text to speech in 254 KB, engine included. Offline WebAssembly WAV synthesis with no API key.",
      defaults: { name: "Kanti Tiny TTS" },
      inputs: ["main"],
      outputs: ["main"],
      properties: [
        {
          displayName: "Text",
          name: "text",
          type: "string",
          default: "",
          required: true,
          description: "English text to convert to 24 kHz mono WAV speech.",
        },
        {
          displayName: "Binary Property",
          name: "binaryPropertyName",
          type: "string",
          default: "data",
          description: "Output binary property name for the WAV file.",
        },
        {
          displayName: "File Name",
          name: "fileName",
          type: "string",
          default: "kanti.wav",
        },
        {
          displayName: "Seed",
          name: "seed",
          type: "number",
          default: DEFAULT_SEED,
        },
      ],
    };
  }

  async execute() {
    const items = this.getInputData();
    const engine = getEngine();
    const returnData = [];
    for (let i = 0; i < items.length; i++) {
      try {
        const text = this.getNodeParameter("text", i);
        const propName = this.getNodeParameter("binaryPropertyName", i, "data");
        const fileName = this.getNodeParameter("fileName", i, "kanti.wav");
        const seed = Number(this.getNodeParameter("seed", i, DEFAULT_SEED)) >>> 0;
        const wav = engine.sayWav(text, seed);
        const binaryData = await this.helpers.prepareBinaryData(wav, fileName, "audio/wav");
        returnData.push({
          json: {
            ...items[i].json,
            kanti: {
              sampleRate: SAMPLE_RATE,
              durationSeconds: Number((((wav.length - 44) / 2) / SAMPLE_RATE).toFixed(3)),
              bytes: wav.length,
            },
          },
          binary: {
            ...(items[i].binary || {}),
            [propName]: binaryData,
          },
        });
      } catch (err) {
        if (this.continueOnFail && this.continueOnFail()) {
          returnData.push({ json: { error: err.message }, pairedItem: { item: i } });
          continue;
        }
        throw err;
      }
    }
    return [returnData];
  }
}

module.exports = { KantiTts, KantiEmptyTextError, getEngine, SAMPLE_RATE, DEFAULT_SEED };
