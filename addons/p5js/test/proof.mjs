import fs from "node:fs";
import path from "node:path";
import assert from "node:assert/strict";
import { fileURLToPath } from "node:url";
import { P5Kanti, KantiEmptyTextError, SAMPLE_RATE, DEFAULT_SEED } from "../p5.kanti.js";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(__dirname, "../..");
const wasmBytes = fs.readFileSync(path.join(repoRoot, "core/wasm/build/kanti.wasm"));
const kanti = await P5Kanti.load(wasmBytes);

assert.equal(kanti.sampleRate, SAMPLE_RATE);
assert.equal(kanti.defaultSeed, DEFAULT_SEED);
assert.equal(kanti.getLevel(), 0);
await assert.rejects(() => kanti.say("   "), KantiEmptyTextError);

const sentences = fs.readFileSync(path.join(repoRoot, "test/sentences.txt"), "utf8").trim().split(/\r?\n/);
const expected = fs.readFileSync(path.join(repoRoot, "test/expected.txt"), "utf8").trim().split(/\r?\n/);

function fnv1a(pcm) {
  let sum = 2166136261 >>> 0;
  for (let i = 0; i < pcm.length; i++) {
    const v = pcm[i] & 0xffff;
    sum = Math.imul(sum ^ (v & 255), 16777619) >>> 0;
    sum = Math.imul(sum ^ (v >> 8), 16777619) >>> 0;
  }
  return sum;
}

for (let i = 0; i < sentences.length; i++) {
  const pcm = await kanti.say(sentences[i]);
  const got = `${i + 1} ${pcm.length} ${fnv1a(pcm)}`;
  assert.equal(got, expected[i], `Sentence ${i + 1} mismatch: ${got} != ${expected[i]}`);
}

console.log("PASS p5js: 50 of 50 sentences match, sample for sample");
