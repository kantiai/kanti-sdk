import { getNativeKantiTts, setNativeKantiTtsForTesting } from "./nativeRuntime";
import type { NativeKantiTtsSpec } from "./nativeRuntime";

export type KantiErrorCode =
  | "EMPTY_TEXT"
  | "SYNTHESIS_FAILED"
  | "AUDIO_ERROR"
  | "NATIVE_UNAVAILABLE";

export class KantiError extends Error {
  public readonly code: KantiErrorCode;

  constructor(code: KantiErrorCode, message: string) {
    super(message);
    this.name = "KantiError";
    this.code = code;
  }
}

/** The last argument is a seed or these options. */
export interface KantiSpeechOptions {
  /** Unsigned 32-bit integer. The same seed gives the same samples. */
  seed?: number;
  /** From 0.5 (half as fast) to 2 (twice as fast). The normal speed is 1. Values beyond that range are held at its ends. */
  speed?: number;
}

export const sampleRate = 24000;
export const defaultSeed = 0x5eed1234;

export { setNativeKantiTtsForTesting };
export type { NativeKantiTtsSpec };

let pendingChain: Promise<unknown> = Promise.resolve();

function serialize<T>(work: () => Promise<T>): Promise<T> {
  const next = pendingChain.then(work, work);
  pendingChain = next.catch(() => {});
  return next;
}

function validateText(text: string): void {
  if (typeof text !== "string" || text.trim().length === 0) {
    throw new KantiError("EMPTY_TEXT", "Text must not be empty or whitespace.");
  }
}

function normalizeSeed(seed?: number): number {
  if (seed === undefined || seed === 0) {
    return defaultSeed;
  }
  return seed >>> 0;
}

// Values beyond the range are held at its ends.
function normalizeSpeed(speed: number = 1): number {
  if (typeof speed !== "number" || Number.isNaN(speed)) {
    throw new TypeError("Speed must be a number from 0.5 to 2.");
  }
  return Math.min(2, Math.max(0.5, speed));
}

function settings(options?: number | KantiSpeechOptions): { seed: number; speed: number } {
  const { seed, speed } = typeof options === "object" && options ? options : { seed: options as number | undefined, speed: 1 };
  return { seed: normalizeSeed(seed), speed: normalizeSpeed(speed) };
}

const BASE64_CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
const BASE64_LOOKUP = new Uint8Array(128).fill(255);
for (let i = 0; i < BASE64_CHARS.length; i++) {
  BASE64_LOOKUP[BASE64_CHARS.charCodeAt(i)] = i;
}

function decodeBase64ToBytes(b64: string): Uint8Array {
  const g = globalThis as { Buffer?: { from(input: string, enc: string): Uint8Array } };
  if (g.Buffer && typeof g.Buffer.from === "function") {
    const buf = g.Buffer.from(b64, "base64");
    return new Uint8Array(buf.buffer, buf.byteOffset, buf.byteLength);
  }
  const clean = b64.replace(/[\r\n\s]/g, "").replace(/=+$/, "");
  const outLen = (clean.length * 3) >>> 2;
  const out = new Uint8Array(outLen);
  let outPos = 0;
  for (let i = 0; i < clean.length; i += 4) {
    const a = BASE64_LOOKUP[clean.charCodeAt(i)] ?? 0;
    const b = BASE64_LOOKUP[clean.charCodeAt(i + 1)] ?? 0;
    const c = i + 2 < clean.length ? BASE64_LOOKUP[clean.charCodeAt(i + 2)] : 0;
    const d = i + 3 < clean.length ? BASE64_LOOKUP[clean.charCodeAt(i + 3)] : 0;
    const triple = (a << 18) | (b << 12) | (c << 6) | d;
    if (outPos < outLen) out[outPos++] = (triple >>> 16) & 0xff;
    if (outPos < outLen) out[outPos++] = (triple >>> 8) & 0xff;
    if (outPos < outLen) out[outPos++] = triple & 0xff;
  }
  return out;
}

function bytesToInt16LE(bytes: Uint8Array): Int16Array {
  const count = bytes.byteLength >>> 1;
  const out = new Int16Array(count);
  const view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
  for (let i = 0; i < count; i++) {
    out[i] = view.getInt16(i * 2, true);
  }
  return out;
}

export function encodeWav(pcm: Int16Array, rate: number = sampleRate): Uint8Array {
  const dataBytes = pcm.length * 2;
  const out = new Uint8Array(44 + dataBytes);
  const view = new DataView(out.buffer);
  const writeAscii = (offset: number, s: string) => {
    for (let i = 0; i < s.length; i++) {
      out[offset + i] = s.charCodeAt(i);
    }
  };
  writeAscii(0, "RIFF");
  view.setUint32(4, 36 + dataBytes, true);
  writeAscii(8, "WAVEfmt ");
  view.setUint32(16, 16, true);
  view.setUint16(20, 1, true);
  view.setUint16(22, 1, true);
  view.setUint32(24, rate, true);
  view.setUint32(28, rate * 2, true);
  view.setUint16(32, 2, true);
  view.setUint16(34, 16, true);
  writeAscii(36, "data");
  view.setUint32(40, dataBytes, true);

  for (let i = 0; i < pcm.length; i++) {
    view.setInt16(44 + i * 2, pcm[i], true);
  }
  return out;
}

async function resolveOrThrow(): Promise<NativeKantiTtsSpec> {
  try {
    return await getNativeKantiTts();
  } catch (err) {
    throw new KantiError(
      "NATIVE_UNAVAILABLE",
      err instanceof Error ? err.message : "KantiTts native module is unavailable."
    );
  }
}

export async function warmUp(): Promise<void> {
  const mod = await resolveOrThrow();
  await serialize(() => mod.warmUp());
}

export async function say(text: string, options?: number | KantiSpeechOptions): Promise<Int16Array> {
  validateText(text);
  const { seed, speed } = settings(options);
  const mod = await resolveOrThrow();
  return serialize(async () => {
    const b64 = await mod.sayBase64(text, seed, speed);
    if (!b64 || b64.length === 0) {
      throw new KantiError("SYNTHESIS_FAILED", "Kanti Tiny produced no speech for the input text.");
    }
    return bytesToInt16LE(decodeBase64ToBytes(b64));
  });
}

export async function sayWav(text: string, options?: number | KantiSpeechOptions): Promise<Uint8Array> {
  const pcm = await say(text, options);
  return encodeWav(pcm, sampleRate);
}

export async function stream(
  text: string,
  onSamples: (chunk: Int16Array) => void,
  options?: number | KantiSpeechOptions
): Promise<number> {
  validateText(text);
  const { seed, speed } = settings(options);
  const mod = await resolveOrThrow();
  return serialize(async () => {
    let total = 0;
    if (typeof mod.streamChunks === "function") {
      total = await mod.streamChunks(text, seed, (chunkB64) => {
        const pcm = bytesToInt16LE(decodeBase64ToBytes(chunkB64));
        if (pcm.length > 0) {
          onSamples(pcm);
        }
      }, speed);
    } else if (typeof mod.streamBase64 === "function" && typeof mod.subscribeChunk === "function") {
      const sub = mod.subscribeChunk((chunkB64) => {
        const pcm = bytesToInt16LE(decodeBase64ToBytes(chunkB64));
        if (pcm.length > 0) onSamples(pcm);
      });
      try {
        total = await mod.streamBase64(text, seed, speed);
      } finally {
        sub.remove();
      }
    } else {
      const b64 = await mod.sayBase64(text, seed, speed);
      const pcm = bytesToInt16LE(decodeBase64ToBytes(b64));
      for (let off = 0; off < pcm.length; off += 192) {
        onSamples(pcm.subarray(off, Math.min(off + 192, pcm.length)));
      }
      total = pcm.length;
    }
    if (total <= 0) {
      throw new KantiError("SYNTHESIS_FAILED", "Kanti Tiny produced no speech for the input text.");
    }
    return total;
  });
}

export async function speak(text: string, options?: number | KantiSpeechOptions): Promise<void> {
  validateText(text);
  const { seed, speed } = settings(options);
  const mod = await resolveOrThrow();
  return serialize(async () => {
    await mod.speak(text, seed, speed);
  });
}

export async function stop(): Promise<void> {
  const mod = await resolveOrThrow();
  await mod.stop();
}
