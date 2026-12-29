"use strict";
const fs = require("node:fs");
const path = require("node:path");
const assert = require("node:assert/strict");
const { KantiObsidianEngine, KantiEmptyTextError, stripMarkdownForSpeech, decodeBase64, EMBEDDED_WASM_BASE64 } = require("../dist/main");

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
  assert.equal(stripMarkdownForSpeech("---\ntitle: X\n---\n# Heading\nSee [[Page|this link]]."), "Heading See this link.");
  const engine = await KantiObsidianEngine.create(decodeBase64(EMBEDDED_WASM_BASE64));
  await assert.rejects(() => engine.say("  "), KantiEmptyTextError);

  const repoRoot = path.resolve(__dirname, "../..");
  const sentences = fs.readFileSync(path.join(repoRoot, "test/sentences.txt"), "utf8").trim().split(/\r?\n/);
  const expected = fs.readFileSync(path.join(repoRoot, "test/expected.txt"), "utf8").trim().split(/\r?\n/);
  for (let i = 0; i < sentences.length; i++) {
    const pcm = await engine.say(sentences[i]);
    const got = `${i + 1} ${pcm.length} ${fnv1a(pcm)}`;
    assert.equal(got, expected[i], `Sentence ${i + 1} mismatch: ${got} != ${expected[i]}`);
  }
  console.log("PASS obsidian: 50 of 50 sentences match, sample for sample");
}
main().catch((err) => { console.error(err); process.exit(1); });
