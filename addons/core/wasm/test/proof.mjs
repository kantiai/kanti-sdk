import fs from "node:fs";
import { createRequire } from "node:module";
import path from "node:path";
import assert from "node:assert/strict";
import { fileURLToPath } from "node:url";
import { KantiWasmEngine, KantiEmptyTextError, SAMPLE_RATE, DEFAULT_SEED } from "../kanti-wasm.mjs";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(__dirname, "../../..");

const require = createRequire(import.meta.url);
const wasmBytes = fs.readFileSync(require("../find.js"));
const fastBytes = fs.readFileSync(require("../find-simd.js"));
const sentences = fs.readFileSync(path.join(repoRoot, "test/sentences.txt"), "utf8").trim().split(/\r?\n/);
const expected = fs.readFileSync(path.join(repoRoot, "test/expected.txt"), "utf8").trim().split(/\r?\n/);

assert.equal(sentences.length, 50);
assert.equal(expected.length, 50);

const engine = await KantiWasmEngine.fromBytes(wasmBytes);
assert.equal(engine.sampleRate, SAMPLE_RATE);
assert.equal(engine.defaultSeed, DEFAULT_SEED);

// Empty text rejection check
await assert.rejects(() => engine.say(""), KantiEmptyTextError);
await assert.rejects(() => engine.say("   \t\n "), KantiEmptyTextError);

function fnv1a(pcm) {
  let sum = 2166136261 >>> 0;
  for (let i = 0; i < pcm.length; i++) {
    const v = pcm[i] & 0xffff;
    sum = Math.imul(sum ^ (v & 255), 16777619) >>> 0;
    sum = Math.imul(sum ^ (v >> 8), 16777619) >>> 0;
  }
  return sum;
}

for (const voice of [engine, await KantiWasmEngine.fromBytes(fastBytes)]) for (let i = 0; i < sentences.length; i++) {
  const pcm = await voice.say(sentences[i]);
  const line = `${i + 1} ${pcm.length} ${fnv1a(pcm)}`;
  assert.equal(line, expected[i], `Sentence ${i + 1} mismatch: got "${line}", expected "${expected[i]}"`);
}

// Verify WAV encoding on sentence 13
const wav = await engine.sayWav(sentences[12]);
assert.equal(Buffer.from(wav.subarray(0, 4)).toString("ascii"), "RIFF");
assert.equal(Buffer.from(wav.subarray(8, 12)).toString("ascii"), "WAVE");

console.log(`PASS core/wasm: 50 of 50 sentences match with both files, sample for sample (${wasmBytes.length} and ${fastBytes.length} bytes)`);
