"use strict";
const fs = require("node:fs");
const path = require("node:path");
const assert = require("node:assert/strict");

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
  const html = fs.readFileSync(path.join(__dirname, "../dist/Sidebar.html"), "utf8");
  const match = html.match(/const KANTI_WASM_B64 = "([^"]+)"/);
  assert.ok(match && match[1].length > 100000, "Missing embedded WASM in Sidebar.html");
  const wasmBytes = Buffer.from(match[1], "base64");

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

  const say = (text) => {
    const enc = new TextEncoder().encode(text);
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
    return out;
  };

  // Validate appsscript.json
  const manifest = JSON.parse(fs.readFileSync(path.join(__dirname, "../dist/appsscript.json"), "utf8"));
  assert.ok(Array.isArray(manifest.oauthScopes) && manifest.oauthScopes.length === 3);

  const sentences = fs.readFileSync(path.join(repoRoot, "test/sentences.txt"), "utf8").trim().split(/\r?\n/);
  const expected = fs.readFileSync(path.join(repoRoot, "test/expected.txt"), "utf8").trim().split(/\r?\n/);
  for (let i = 0; i < sentences.length; i++) {
    const pcm = say(sentences[i]);
    const got = `${i + 1} ${pcm.length} ${fnv1a(pcm)}`;
    assert.equal(got, expected[i], `Sentence ${i + 1} mismatch: ${got} != ${expected[i]}`);
  }
  console.log("PASS google-workspace: 50 of 50 sentences match, sample for sample");
}
main().catch((err) => { console.error(err); process.exit(1); });
