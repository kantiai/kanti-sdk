"use strict";

const fs = require("node:fs");
const path = require("node:path");
const { Worker } = require("node:worker_threads");

const SAMPLE_RATE = 24000;
const DEFAULT_SEED = 0x5EED1234;

class KantiError extends Error {
  constructor(message, code = "KANTI_ERROR") {
    super(message);
    this.name = "KantiError";
    this.code = code;
  }
}

class KantiEmptyTextError extends KantiError {
  constructor(message = "Text to speak must not be empty.") {
    super(message, "KANTI_EMPTY_TEXT");
    this.name = "KantiEmptyTextError";
  }
}

class KantiSynthesisError extends KantiError {
  constructor(message = "Kanti Tiny could not synthesize the provided text.") {
    super(message, "KANTI_SYNTHESIS_ERROR");
    this.name = "KANTI_SYNTHESIS_ERROR";
  }
}

function encodeWav(pcm, sampleRate = SAMPLE_RATE) {
  const dataBytes = pcm.length * 2;
  const buf = Buffer.allocUnsafe(44 + dataBytes);
  buf.write("RIFF", 0, "ascii");
  buf.writeUInt32LE(36 + dataBytes, 4);
  buf.write("WAVEfmt ", 8, "ascii");
  buf.writeUInt32LE(16, 16);
  buf.writeUInt16LE(1, 20);
  buf.writeUInt16LE(1, 22);
  buf.writeUInt32LE(sampleRate, 24);
  buf.writeUInt32LE(sampleRate * 2, 28);
  buf.writeUInt16LE(2, 32);
  buf.writeUInt16LE(16, 34);
  buf.write("data", 36, "ascii");
  buf.writeUInt32LE(dataBytes, 40);
  for (let i = 0; i < pcm.length; i++) {
    buf.writeInt16LE(pcm[i], 44 + i * 2);
  }
  return buf;
}

class KantiWorkerClient {
  constructor(wasmPath) {
    this.sampleRate = SAMPLE_RATE;
    this.defaultSeed = DEFAULT_SEED;
    this._wasmPath = wasmPath || path.join(__dirname, "..", "wasm", "kanti.wasm");
    this._worker = null;
    this._nextId = 1;
    this._pending = new Map();
    this._queue = Promise.resolve();
  }

  _ensureWorker() {
    if (this._worker) return this._worker;
    if (!fs.existsSync(this._wasmPath)) {
      throw new KantiError(`WASM module not found at ${this._wasmPath}`, "KANTI_WASM_MISSING");
    }
    const worker = new Worker(path.join(__dirname, "worker.js"), {
      workerData: { wasmPath: this._wasmPath },
      execArgv: [],
    });
    worker.on("message", (msg) => {
      const entry = this._pending.get(msg.id);
      if (!entry) return;
      if (msg.type === "chunk") {
        if (entry.onSamples) {
          const pcm = new Int16Array(msg.buffer);
          const keep = entry.onSamples(pcm);
          if (keep === false) {
            entry.aborted = true;
          }
        }
        return;
      }
      this._pending.delete(msg.id);
      if (msg.type === "done") {
        entry.resolve(msg.totalSamples);
      } else if (msg.type === "error") {
        const err =
          msg.code === "KANTI_EMPTY_TEXT"
            ? new KantiEmptyTextError(msg.message)
            : new KantiSynthesisError(msg.message);
        entry.reject(err);
      }
    });
    worker.on("error", (err) => {
      for (const entry of this._pending.values()) entry.reject(err);
      this._pending.clear();
      if (this._worker === worker) this._worker = null;
    });
    worker.on("exit", (code) => {
      if (this._pending.size > 0) {
        const err = new KantiSynthesisError(`Kanti worker exited unexpectedly (${code}).`);
        for (const entry of this._pending.values()) entry.reject(err);
        this._pending.clear();
      }
      if (this._worker === worker) this._worker = null;
    });
    this._worker = worker;
    return worker;
  }

  _enqueue(task) {
    const p = this._queue.then(task, task);
    this._queue = p.then(() => {}, () => {});
    return p;
  }

  stream(text, onSamples, options = {}) {
    if (typeof text !== "string" || text.trim().length === 0) {
      return Promise.reject(new KantiEmptyTextError());
    }
    if (typeof onSamples !== "function") {
      return Promise.reject(new KantiError("onSamples must be a function.", "KANTI_INVALID_CALLBACK"));
    }
    const seed = (options.seed === undefined ? DEFAULT_SEED : options.seed) >>> 0;
    return this._enqueue(
      () =>
        new Promise((resolve, reject) => {
          const worker = this._ensureWorker();
          const id = this._nextId++;
          this._pending.set(id, { resolve, reject, onSamples, aborted: false });
          worker.postMessage({ id, text, seed });
        })
    );
  }

  async say(text, options = {}) {
    if (typeof text !== "string" || text.trim().length === 0) {
      throw new KantiEmptyTextError();
    }
    const chunks = [];
    let total = 0;
    await this.stream(
      text,
      (pcm) => {
        chunks.push(pcm);
        total += pcm.length;
      },
      options
    );
    const out = new Int16Array(total);
    let off = 0;
    for (const c of chunks) {
      out.set(c, off);
      off += c.length;
    }
    return out;
  }

  async sayWav(text, options = {}) {
    const pcm = await this.say(text, options);
    return encodeWav(pcm, SAMPLE_RATE);
  }

  async dispose() {
    if (this._worker) {
      const w = this._worker;
      this._worker = null;
      await w.terminate();
    }
  }
}

module.exports = {
  SAMPLE_RATE,
  DEFAULT_SEED,
  KantiError,
  KantiEmptyTextError,
  KantiSynthesisError,
  KantiWorkerClient,
  encodeWav,
};
