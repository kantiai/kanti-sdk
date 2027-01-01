import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { createRequire } from "node:module";
import { fileURLToPath } from "node:url";

import {
  KantiError,
  defaultSeed,
  sampleRate,
  say,
  sayWav,
  setNativeKantiTtsForTesting,
  speak,
  stop,
  stream,
  warmUp,
} from "../dist/esm/index.js";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(__dirname, "../..");
const addonPath = process.env.KANTI_RN_ADDON;
assert.ok(addonPath, "KANTI_RN_ADDON environment variable must point to compiled host addon");

const require = createRequire(import.meta.url);
const nativeAddon = require(addonPath);

let spokenCount = 0;
let stopCount = 0;

setNativeKantiTtsForTesting({
  sampleRate,
  defaultSeed,
  async warmUp() {
    nativeAddon.warmUp();
  },
  async sayBase64(text: string, seed: number, speed: number): Promise<string> {
    const buf: Buffer = nativeAddon.sayBuffer(text, seed, speed);
    return buf.toString("base64");
  },
  async streamChunks(
    text: string,
    seed: number,
    onChunk: (pcmBase64: string) => void,
    speed: number
  ): Promise<number> {
    return nativeAddon.streamChunks(text, seed, (buf: Buffer) => {
      onChunk(buf.toString("base64"));
    }, speed);
  },
  async speak(text: string, seed: number, speed: number): Promise<void> {
    const buf: Buffer = nativeAddon.sayBuffer(text, seed, speed);
    assert.ok(buf.byteLength > 0);
    spokenCount++;
  },
  async stop(): Promise<void> {
    stopCount++;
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

assert.equal(sentences.length, 50);
assert.equal(expected.length, 50);
assert.equal(sampleRate, 24000);
assert.equal(defaultSeed, 0x5eed1234);

await warmUp();

// 1. All 50 sentences via say()
for (let i = 0; i < 50; i++) {
  const pcm = await say(sentences[i]);
  assert.equal(pcm.length, expected[i].samples, `say sentence ${i + 1} count`);
  assert.equal(fnv1a(pcm), expected[i].sum, `say sentence ${i + 1} checksum`);
}

// 2. All 50 sentences via stream()
for (let i = 0; i < 50; i++) {
  const chunks: Int16Array[] = [];
  const total = await stream(sentences[i], (c) => {
    assert.ok(c.length > 0 && c.length <= 192);
    chunks.push(c);
  });
  assert.equal(total, expected[i].samples, `stream sentence ${i + 1} total`);
  const merged = new Int16Array(total);
  let pos = 0;
  for (const c of chunks) {
    merged.set(c, pos);
    pos += c.length;
  }
  assert.equal(fnv1a(merged), expected[i].sum, `stream sentence ${i + 1} checksum`);
}

// 3. sayWav() matches say() and valid WAV header
const wavSentence = "Good morning, the coffee is ready.";
const refPcm = await say(wavSentence);
const wav = await sayWav(wavSentence);
assert.equal(wav.byteLength, 44 + refPcm.length * 2);
assert.equal(Buffer.from(wav.subarray(0, 4)).toString("ascii"), "RIFF");
assert.equal(Buffer.from(wav.subarray(8, 12)).toString("ascii"), "WAVE");
const dv = new DataView(wav.buffer, wav.byteOffset, wav.byteLength);
assert.equal(dv.getUint32(24, true), 24000);
assert.equal(dv.getUint16(22, true), 1);
assert.equal(dv.getUint16(34, true), 16);
for (let i = 0; i < refPcm.length; i++) {
  assert.equal(dv.getInt16(44 + i * 2, true), refPcm[i]);
}

// 4. Empty / whitespace text rejected with typed KantiError
for (const bad of ["", " ", "  \t\n  "]) {
  await assert.rejects(() => say(bad), (err: unknown) => {
    assert.ok(err instanceof KantiError);
    assert.equal(err.code, "EMPTY_TEXT");
    return true;
  });
  await assert.rejects(() => stream(bad, () => {}), (err: unknown) => {
    assert.ok(err instanceof KantiError);
    assert.equal(err.code, "EMPTY_TEXT");
    return true;
  });
  await assert.rejects(() => speak(bad), (err: unknown) => {
    assert.ok(err instanceof KantiError);
    assert.equal(err.code, "EMPTY_TEXT");
    return true;
  });
}

// 5. Long text allowed & concurrent promises serialized
const longText = Array(12).fill("Hello, welcome to Kanti Tiny on React Native.").join(" ");
const longPcm = await say(longText);
assert.ok(longPcm.length > sampleRate * 10);

const parallel = await Promise.all(
  sentences.slice(0, 6).map(async (s, i) => {
    const pcm = await say(s);
    assert.equal(pcm.length, expected[i].samples);
    assert.equal(fnv1a(pcm), expected[i].sum);
  })
);
assert.equal(parallel.length, 6);

// A text over the 1,023 phonemes of one engine call is spoken to its end, as in npm and Python.
const wholeText = Array(40).fill("The boat left the harbour at noon and the wind was calm.").join(" ");
const wholePcm = await say(wholeText);
assert.equal(wholePcm.length, 2636160);
assert.equal(fnv1a(wholePcm), 466356988);

// The speaking speed: the same samples as the engine at five speeds, and the normal speed by default.
const speeds = fs.readFileSync(path.join(repoRoot, "../test/speed.txt"), "utf8").trim().split(/\r?\n/).map((row) => row.split(" ").map(Number));
assert.equal(speeds.length, 50);
for (const [line, speed, samples, sum] of speeds) {
  const pcm = await say(sentences[line - 1], { speed });
  assert.equal(pcm.length, samples, `line ${line} at ${speed}`);
  assert.equal(fnv1a(pcm), sum, `line ${line} at ${speed} checksum`);
  let streamed = 0;
  assert.equal(await stream(sentences[line - 1], (c) => { streamed += c.length; }, { speed }), samples);
  assert.equal(streamed, samples);
}
assert.equal((await say(sentences[0], { speed: 9 })).length, speeds[4][2]);
assert.equal((await say(sentences[0], { speed: 0 })).length, speeds[0][2]);
for (const options of [undefined, defaultSeed, {}, { speed: 1 }, { seed: defaultSeed }]) {
  assert.equal(fnv1a(await say(sentences[0], options)), expected[0].sum);
}
await assert.rejects(() => say("hi", { speed: NaN }), TypeError);

await speak("Your coffee is ready.", { speed: 1.25 });
await stop();
assert.equal(spokenCount, 1);
assert.equal(stopCount, 1);

console.log("React Native + Expo wrapper: 50 of 50 sentences match (say + stream + sayWav + errors + concurrency + speed)");
