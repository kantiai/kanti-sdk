"use strict";

const fs = require("node:fs");
const path = require("node:path");
const assert = require("node:assert/strict");
const { execFileSync } = require("node:child_process");
const {
  KantiWorkerClient,
  KantiEmptyTextError,
  SAMPLE_RATE,
  DEFAULT_SEED,
} = require("../src/engine");
const {
  formatTaskAnnouncement,
  formatDiagnosticSpoken,
} = require("../src/format");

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
  const sentences = fs
    .readFileSync(path.join(repoRoot, "test/sentences.txt"), "utf8")
    .trim()
    .split(/\r?\n/);
  const expected = fs
    .readFileSync(path.join(repoRoot, "test/expected.txt"), "utf8")
    .trim()
    .split(/\r?\n/);

  assert.equal(sentences.length, 50);
  assert.equal(expected.length, 50);

  // Test formatting helpers for real IDE tasks & diagnostics
  assert.equal(
    formatTaskAnnouncement("npm: test", 0, 14.2),
    "npm test finished in 14 seconds."
  );
  assert.equal(
    formatTaskAnnouncement("cargo_build", 1, 65),
    "cargo build failed with exit code 1 after 1 minute 5 seconds."
  );
  assert.equal(
    formatDiagnosticSpoken({
      severity: 0,
      range: { start: { line: 41 } },
      message: "Cannot find name 'foo'.",
    }),
    "Line 42, error: Cannot find name 'foo'."
  );

  // Test worker-thread WASM wrapper on all 50 reference sentences
  const client = new KantiWorkerClient();
  try {
    assert.equal(client.sampleRate, SAMPLE_RATE);
    assert.equal(client.defaultSeed, DEFAULT_SEED);

    await assert.rejects(() => client.say(""), KantiEmptyTextError);
    await assert.rejects(() => client.say("   \n\t "), KantiEmptyTextError);

    for (let i = 0; i < sentences.length; i++) {
      const pcm = await client.say(sentences[i]);
      const got = `${i + 1} ${pcm.length} ${fnv1a(pcm)}`;
      assert.equal(got, expected[i], `Sentence ${i + 1} mismatch: ${got} != ${expected[i]}`);
    }

    // Verify streaming callback delivers <= 192-sample chunks
    let streamCount = 0;
    let maxChunk = 0;
    await client.stream(sentences[12], (chunk) => {
      streamCount += chunk.length;
      if (chunk.length > maxChunk) maxChunk = chunk.length;
    });
    assert.equal(streamCount, 47232);
    assert.ok(maxChunk <= 192);

    // Verify VSIX archive contains required files
    const vsixPath = path.join(__dirname, "..", "dist", "kanti-tts-1.1.0.vsix");
    assert.ok(fs.existsSync(vsixPath), "VSIX not built");
    const entries = execFileSync("unzip", ["-Z1", vsixPath], { encoding: "utf8" }).split(/\r?\n/);
    for (const req of [
      "[Content_Types].xml",
      "extension.vsixmanifest",
      "extension/package.json",
      "extension/wasm/kanti.wasm",
      "extension/wasm/kanti-simd.wasm",
      "extension/assets/icon.png",
      "extension/LICENSE.txt",
      "extension/NOTICE",
      "extension/CMUDICT-LICENSE",
    ]) {
      assert.ok(entries.includes(req), `Missing ${req} inside VSIX`);
    }
    // The Marketplace refuses an archive with an empty file type.
    const types = execFileSync("unzip", ["-p", vsixPath, "\\[Content_Types\\].xml"], { encoding: "utf8" });
    assert.ok(types.includes('Extension=".wasm"') && !types.includes('Extension=""'), "Bad content types");

    console.log(
      `PASS vscode: 50 of 50 sentences match, sample for sample (${fs.statSync(vsixPath).size} bytes VSIX)`
    );
  } finally {
    await client.dispose();
  }
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
