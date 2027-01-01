import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { createRequire } from "node:module";
import { fileURLToPath } from "node:url";

import {
  KantiError,
  KantiTts,
  defaultSeed,
  sampleRate,
  setCapacitorBridgeForTesting,
} from "../dist/esm/index.js";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(__dirname, "../..");
const addonPath = process.env.KANTI_CAP_ADDON;
assert.ok(addonPath, "KANTI_CAP_ADDON must be set");

const require = createRequire(import.meta.url);
const nativeAddon = require(addonPath);

let spoke = 0;
let stopped = 0;

setCapacitorBridgeForTesting({
  async warmUp() {
    nativeAddon.warmUp();
  },
  async sayBase64({ text, seed, speed }) {
    const buf: Buffer = nativeAddon.sayBuffer(text, seed, speed);
    return { pcmBase64: buf.toString("base64") };
  },
  async streamBase64({ text, seed, speed }, onChunk) {
    const samples: number = nativeAddon.stream(text, seed, (buf: Buffer) => {
      onChunk(buf.toString("base64"));
    }, speed);
    return { samples };
  },
  async speak({ text, seed, speed }) {
    const buf: Buffer = nativeAddon.sayBuffer(text, seed, speed);
    assert.ok(buf.byteLength > 0);
    spoke++;
  },
  async stop() {
    stopped++;
  },
});

function fnv1a(pcm: Int16Array): number {
  let sum = 2166136261 >>> 0;
  for (let i = 0; i < pcm.length; i++) {
    const v = pcm[i] & 0xffff;
    sum = Math.imul((sum ^ (v & 0xff)) >>> 0, 16777619) >>> 0;
    sum = Math.imul((sum ^ ((v >>> 8) & 0xff)) >>> 0, 16777619) >>> 0;
  }
  return sum >>> 0;
}

const sentences = fs
  .readFileSync(path.join(repoRoot, "test/sentences.txt"), "utf8")
  .trim()
  .split(/\r?\n/);
const expected = fs
  .readFileSync(path.join(repoRoot, "test/expected.txt"), "utf8")
  .trim()
  .split(/\r?\n/)
  .map((line) => {
    const [idx, samples, sum] = line.trim().split(/\s+/).map(Number);
    return { idx, samples, sum };
  });

assert.equal(sampleRate, 24000);
assert.equal(defaultSeed, 0x5eed1234);
await KantiTts.warmUp();

for (let i = 0; i < 50; i++) {
  const pcm = await KantiTts.say(sentences[i]);
  assert.equal(pcm.length, expected[i].samples, `say ${i + 1}`);
  assert.equal(fnv1a(pcm), expected[i].sum, `say checksum ${i + 1}`);
}

for (let i = 0; i < 50; i++) {
  const chunks: Int16Array[] = [];
  const total = await KantiTts.stream(sentences[i], (c) => {
    assert.ok(c.length > 0 && c.length <= 192);
    chunks.push(c);
  });
  assert.equal(total, expected[i].samples, `stream ${i + 1}`);
  const merged = new Int16Array(total);
  let pos = 0;
  for (const c of chunks) {
    merged.set(c, pos);
    pos += c.length;
  }
  assert.equal(fnv1a(merged), expected[i].sum, `stream checksum ${i + 1}`);
}

const wav = await KantiTts.sayWav("Good morning, the coffee is ready.");
const ref = await KantiTts.say("Good morning, the coffee is ready.");
assert.equal(wav.byteLength, 44 + ref.length * 2);
assert.equal(Buffer.from(wav.subarray(0, 4)).toString("ascii"), "RIFF");
assert.equal(Buffer.from(wav.subarray(8, 12)).toString("ascii"), "WAVE");

for (const bad of ["", " ", "  \t\n"]) {
  await assert.rejects(() => KantiTts.say(bad), (err: unknown) => {
    assert.ok(err instanceof KantiError && err.code === "EMPTY_TEXT");
    return true;
  });
}

// A text over the 1,023 phonemes of one engine call is spoken to its end, as in npm and Python.
const longText = Array(40).fill("The boat left the harbour at noon and the wind was calm.").join(" ");
const longPcm = await KantiTts.say(longText);
assert.equal(longPcm.length, 2636160);
assert.equal(fnv1a(longPcm), 466356988);

// The speaking speed: the same samples as the engine at five speeds, and the normal speed by default.
const speeds = fs.readFileSync(path.join(repoRoot, "../test/speed.txt"), "utf8").trim().split(/\r?\n/).map((row) => row.split(" ").map(Number));
assert.equal(speeds.length, 50);
for (const [line, speed, samples, sum] of speeds) {
  const pcm = await KantiTts.say(sentences[line - 1], { speed });
  assert.equal(pcm.length, samples, `line ${line} at ${speed}`);
  assert.equal(fnv1a(pcm), sum, `line ${line} at ${speed} checksum`);
  let streamed = 0;
  assert.equal(await KantiTts.stream(sentences[line - 1], (c) => { streamed += c.length; }, { speed }), samples);
  assert.equal(streamed, samples);
}
assert.equal((await KantiTts.say(sentences[0], { speed: 9 })).length, speeds[4][2]);
assert.equal((await KantiTts.say(sentences[0], { speed: 0 })).length, speeds[0][2]);
for (const options of [undefined, defaultSeed, {}, { speed: 1 }, { seed: defaultSeed }]) {
  assert.equal(fnv1a(await KantiTts.say(sentences[0], options)), expected[0].sum);
}
await assert.rejects(() => KantiTts.say("hi", { speed: NaN }), TypeError);

await KantiTts.speak("Your coffee is ready.", { speed: 1.25 });
await KantiTts.stop();
assert.equal(spoke, 1);
assert.equal(stopped, 1);

console.log("Capacitor/Ionic plugin: 50 of 50 sentences match (say + stream + sayWav + errors + speed)");
