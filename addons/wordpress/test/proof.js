"use strict";
const fs = require("node:fs");
const path = require("node:path");
const assert = require("node:assert/strict");
const { execFileSync } = require("node:child_process");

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
  const blockJson = JSON.parse(fs.readFileSync(path.join(__dirname, "../plugin/block/block.json"), "utf8"));
  assert.equal(blockJson.name, "kantiai/listen-post");

  const zipPath = path.join(__dirname, "../dist/kanti-listen-block-1.1.0.zip");
  assert.ok(fs.existsSync(zipPath), "Missing WordPress plugin ZIP");
  const entries = execFileSync("unzip", ["-Z1", zipPath], { encoding: "utf8" }).split(/\r?\n/);
  for (const req of [
    "kanti-listen-block/kanti-listen-block.php",
    "kanti-listen-block/block/block.json",
    "kanti-listen-block/block/view.js",
    "kanti-listen-block/block/worker.js",
    "kanti-listen-block/wasm/kanti.wasm",
    "kanti-listen-block/wasm/kanti-simd.wasm",
    "kanti-listen-block/LICENSE",
    "kanti-listen-block/NOTICE",
    "kanti-listen-block/CMUDICT-LICENSE",
  ]) {
    assert.ok(entries.includes(req), `Missing ${req} in WordPress ZIP`);
  }

  const wasmBytes = fs.readFileSync(path.join(__dirname, "../plugin/wasm/kanti.wasm"));
  let chunks = null, mem = null;
  const { instance } = await WebAssembly.instantiate(wasmBytes, {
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
  const exp = instance.exports;
  mem = exp.memory;
  const textPtr = exp.kanti_text_buf();
  exp.kanti_init();

  const sentences = fs.readFileSync(path.join(repoRoot, "test/sentences.txt"), "utf8").trim().split(/\r?\n/);
  const expected = fs.readFileSync(path.join(repoRoot, "test/expected.txt"), "utf8").trim().split(/\r?\n/);
  for (let i = 0; i < sentences.length; i++) {
    const enc = new TextEncoder().encode(sentences[i]);
    new Uint8Array(mem.buffer, textPtr, enc.length).set(enc);
    chunks = [];
    const rc = exp.kanti_say(enc.length, 0x5EED1234 >>> 0);
    assert.ok(rc > 0);
    let total = 0;
    for (const c of chunks) total += c.length;
    const out = new Int16Array(total);
    let off = 0;
    for (const c of chunks) { out.set(c, off); off += c.length; }
    chunks = null;
    const got = `${i + 1} ${out.length} ${fnv1a(out)}`;
    assert.equal(got, expected[i], `Sentence ${i + 1} mismatch: ${got} != ${expected[i]}`);
  }
  console.log(`PASS wordpress: 50 of 50 sentences match, sample for sample (${fs.statSync(zipPath).size} bytes ZIP)`);
}
main().catch((err) => { console.error(err); process.exit(1); });
