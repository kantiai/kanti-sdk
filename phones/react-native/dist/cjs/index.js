"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.setNativeKantiTtsForTesting = exports.defaultSeed = exports.sampleRate = exports.KantiError = void 0;
exports.encodeWav = encodeWav;
exports.warmUp = warmUp;
exports.say = say;
exports.sayWav = sayWav;
exports.stream = stream;
exports.speak = speak;
exports.stop = stop;
const nativeRuntime_1 = require("./nativeRuntime");
Object.defineProperty(exports, "setNativeKantiTtsForTesting", { enumerable: true, get: function () { return nativeRuntime_1.setNativeKantiTtsForTesting; } });
class KantiError extends Error {
    constructor(code, message) {
        super(message);
        this.name = "KantiError";
        this.code = code;
    }
}
exports.KantiError = KantiError;
exports.sampleRate = 24000;
exports.defaultSeed = 0x5eed1234;
let pendingChain = Promise.resolve();
function serialize(work) {
    const next = pendingChain.then(work, work);
    pendingChain = next.catch(() => { });
    return next;
}
function validateText(text) {
    if (typeof text !== "string" || text.trim().length === 0) {
        throw new KantiError("EMPTY_TEXT", "Text must not be empty or whitespace.");
    }
}
function normalizeSeed(seed) {
    if (seed === undefined || seed === 0) {
        return exports.defaultSeed;
    }
    return seed >>> 0;
}
// Values beyond the range are held at its ends.
function normalizeSpeed(speed = 1) {
    if (typeof speed !== "number" || Number.isNaN(speed)) {
        throw new TypeError("Speed must be a number from 0.5 to 2.");
    }
    return Math.min(2, Math.max(0.5, speed));
}
function settings(options) {
    const { seed, speed } = typeof options === "object" && options ? options : { seed: options, speed: 1 };
    return { seed: normalizeSeed(seed), speed: normalizeSpeed(speed) };
}
const BASE64_CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
const BASE64_LOOKUP = new Uint8Array(128).fill(255);
for (let i = 0; i < BASE64_CHARS.length; i++) {
    BASE64_LOOKUP[BASE64_CHARS.charCodeAt(i)] = i;
}
function decodeBase64ToBytes(b64) {
    const g = globalThis;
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
        if (outPos < outLen)
            out[outPos++] = (triple >>> 16) & 0xff;
        if (outPos < outLen)
            out[outPos++] = (triple >>> 8) & 0xff;
        if (outPos < outLen)
            out[outPos++] = triple & 0xff;
    }
    return out;
}
function bytesToInt16LE(bytes) {
    const count = bytes.byteLength >>> 1;
    const out = new Int16Array(count);
    const view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
    for (let i = 0; i < count; i++) {
        out[i] = view.getInt16(i * 2, true);
    }
    return out;
}
function encodeWav(pcm, rate = exports.sampleRate) {
    const dataBytes = pcm.length * 2;
    const out = new Uint8Array(44 + dataBytes);
    const view = new DataView(out.buffer);
    const writeAscii = (offset, s) => {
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
async function resolveOrThrow() {
    try {
        return await (0, nativeRuntime_1.getNativeKantiTts)();
    }
    catch (err) {
        throw new KantiError("NATIVE_UNAVAILABLE", err instanceof Error ? err.message : "KantiTts native module is unavailable.");
    }
}
async function warmUp() {
    const mod = await resolveOrThrow();
    await serialize(() => mod.warmUp());
}
async function say(text, options) {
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
async function sayWav(text, options) {
    const pcm = await say(text, options);
    return encodeWav(pcm, exports.sampleRate);
}
async function stream(text, onSamples, options) {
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
        }
        else if (typeof mod.streamBase64 === "function" && typeof mod.subscribeChunk === "function") {
            const sub = mod.subscribeChunk((chunkB64) => {
                const pcm = bytesToInt16LE(decodeBase64ToBytes(chunkB64));
                if (pcm.length > 0)
                    onSamples(pcm);
            });
            try {
                total = await mod.streamBase64(text, seed, speed);
            }
            finally {
                sub.remove();
            }
        }
        else {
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
async function speak(text, options) {
    validateText(text);
    const { seed, speed } = settings(options);
    const mod = await resolveOrThrow();
    return serialize(async () => {
        await mod.speak(text, seed, speed);
    });
}
async function stop() {
    const mod = await resolveOrThrow();
    await mod.stop();
}
