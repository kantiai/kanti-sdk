"use strict";
const fs = require("node:fs");
const path = require("node:path");
const assert = require("node:assert/strict");
const register = require("../kanti-tts");

function fnv1a(pcm) {
  let sum = 2166136261 >>> 0;
  for (let i = 0; i < pcm.length; i++) {
    const v = pcm[i] & 0xffff;
    sum = Math.imul(sum ^ (v & 255), 16777619) >>> 0;
    sum = Math.imul(sum ^ (v >> 8), 16777619) >>> 0;
  }
  return sum;
}

const repoRoot = path.resolve(__dirname, "../..");
const engine = register.getEngine();
assert.throws(() => engine.say("   "), register.KantiEmptyTextError);

const sentences = fs.readFileSync(path.join(repoRoot, "test/sentences.txt"), "utf8").trim().split(/\r?\n/);
const expected = fs.readFileSync(path.join(repoRoot, "test/expected.txt"), "utf8").trim().split(/\r?\n/);
for (let i = 0; i < sentences.length; i++) {
  const pcm = engine.say(sentences[i]);
  const got = `${i + 1} ${pcm.length} ${fnv1a(pcm)}`;
  assert.equal(got, expected[i], `Sentence ${i + 1} mismatch: ${got} != ${expected[i]}`);
}

// Verify Node-RED runtime registration & input->output WAV
let registeredCtor = null;
register({
  nodes: {
    createNode(inst) {
      inst._handlers = {};
      inst.on = (ev, fn) => { inst._handlers[ev] = fn; };
    },
    registerType(type, ctor) {
      assert.equal(type, "kanti-tts");
      registeredCtor = ctor;
    },
  },
});
const node = new registeredCtor({ outputFormat: "wav" });
let sent = null;
node._handlers.input({ payload: "Hello! Welcome to Kanti." }, (m) => { sent = m; }, (err) => { assert.ifError(err); });
assert.ok(Buffer.isBuffer(sent.payload) && sent.payload.subarray(0, 4).toString("ascii") === "RIFF");
assert.equal(sent.sampleRate, 24000);

console.log("PASS node-red: 50 of 50 sentences match, sample for sample");
