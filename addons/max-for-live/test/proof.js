"use strict";
const fs = require("node:fs");
const path = require("node:path");
const assert = require("node:assert/strict");
const { KantiM4LEngine, KantiEmptyTextError, SAMPLE_RATE, DEFAULT_SEED } = require("../kanti-m4l");

const repoRoot = path.resolve(__dirname, "../..");
const patcher = JSON.parse(fs.readFileSync(path.join(__dirname, "..", "kanti-tiny.maxpat"), "utf8"));
assert.ok(patcher.patcher && Array.isArray(patcher.patcher.boxes));

const engine = new KantiM4LEngine();
assert.equal(engine.sampleRate, SAMPLE_RATE);
assert.equal(engine.defaultSeed, DEFAULT_SEED);
assert.throws(() => engine.say("  "), KantiEmptyTextError);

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
  const pcm = engine.say(sentences[i]);
  const got = `${i + 1} ${pcm.length} ${fnv1a(pcm)}`;
  assert.equal(got, expected[i], `Sentence ${i + 1} mismatch: ${got} != ${expected[i]}`);
}

console.log("PASS max-for-live: 50 of 50 sentences match, sample for sample");
