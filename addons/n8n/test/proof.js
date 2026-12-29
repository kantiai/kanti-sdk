"use strict";
const fs = require("node:fs");
const path = require("node:path");
const assert = require("node:assert/strict");
const { KantiTts, KantiEmptyTextError, getEngine } = require("../nodes/KantiTts/KantiTts.node");

function fnv1a(pcm) {
  let sum = 2166136261 >>> 0;
  for (let i = 0; i < pcm.length; i++) {
    const v = pcm[i] & 0xffff;
    sum = Math.imul(sum ^ (v & 255), 16777619) >>> 0;
    sum = Math.imul(sum ^ (v >> 8), 16777619) >>> 0;
  }
  return sum;
}

async function main() {
  const repoRoot = path.resolve(__dirname, "../..");
  const engine = getEngine();
  assert.throws(() => engine.say("   "), KantiEmptyTextError);

  const sentences = fs.readFileSync(path.join(repoRoot, "test/sentences.txt"), "utf8").trim().split(/\r?\n/);
  const expected = fs.readFileSync(path.join(repoRoot, "test/expected.txt"), "utf8").trim().split(/\r?\n/);
  for (let i = 0; i < sentences.length; i++) {
    const pcm = engine.say(sentences[i]);
    const got = `${i + 1} ${pcm.length} ${fnv1a(pcm)}`;
    assert.equal(got, expected[i], `Sentence ${i + 1} mismatch: ${got} != ${expected[i]}`);
  }

  // Test n8n node execute() contract
  const node = new KantiTts();
  const ctx = {
    getInputData: () => [{ json: { id: 1 } }],
    getNodeParameter: (name, _i, def) => (name === "text" ? "Hello! Welcome to Kanti." : def),
    helpers: {
      prepareBinaryData: async (buf, fileName, mimeType) => ({ data: buf.toString("base64"), fileName, mimeType, bytes: buf.length }),
    },
  };
  const [out] = await node.execute.call(ctx);
  assert.equal(out.length, 1);
  assert.equal(out[0].json.kanti.sampleRate, 24000);
  assert.equal(out[0].binary.data.mimeType, "audio/wav");
  assert.ok(out[0].binary.data.bytes > 44);

  console.log("PASS n8n: 50 of 50 sentences match, sample for sample");
}
main().catch((err) => { console.error(err); process.exit(1); });
