import { KantiError } from "./definitions.js";
export { KantiError };
export const sampleRate = 24000;
export const defaultSeed = 0x5eed1234;
let customBridge = null;
let chain = Promise.resolve();
export function setCapacitorBridgeForTesting(bridge) {
    customBridge = bridge;
}
function serialize(work) {
    const next = chain.then(work, work);
    chain = next.catch(() => { });
    return next;
}
function validateText(text) {
    if (typeof text !== "string" || text.trim().length === 0) {
        throw new KantiError("EMPTY_TEXT", "Text must not be empty or whitespace.");
    }
}
function normalizeSeed(seed) {
    return seed === undefined || seed === 0 ? defaultSeed : seed >>> 0;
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
function decodeBase64(b64) {
    const g = globalThis;
    if (g.Buffer && typeof g.Buffer.from === "function") {
        const b = g.Buffer.from(b64, "base64");
        return new Uint8Array(b.buffer, b.byteOffset, b.byteLength);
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
    const n = bytes.byteLength >>> 1;
    const pcm = new Int16Array(n);
    const dv = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
    for (let i = 0; i < n; i++) {
        pcm[i] = dv.getInt16(i * 2, true);
    }
    return pcm;
}
export function encodeWav(pcm, rate = sampleRate) {
    const dataBytes = pcm.length * 2;
    const wav = new Uint8Array(44 + dataBytes);
    const dv = new DataView(wav.buffer);
    const ascii = (off, s) => {
        for (let i = 0; i < s.length; i++)
            wav[off + i] = s.charCodeAt(i);
    };
    ascii(0, "RIFF");
    dv.setUint32(4, 36 + dataBytes, true);
    ascii(8, "WAVEfmt ");
    dv.setUint32(16, 16, true);
    dv.setUint16(20, 1, true);
    dv.setUint16(22, 1, true);
    dv.setUint32(24, rate, true);
    dv.setUint32(28, rate * 2, true);
    dv.setUint16(32, 2, true);
    dv.setUint16(34, 16, true);
    ascii(36, "data");
    dv.setUint32(40, dataBytes, true);
    for (let i = 0; i < pcm.length; i++) {
        dv.setInt16(44 + i * 2, pcm[i], true);
    }
    return wav;
}
async function resolveBridge() {
    if (customBridge)
        return customBridge;
    try {
        const cap = await import("@capacitor/core");
        if (cap && typeof cap.registerPlugin === "function") {
            const plugin = cap.registerPlugin("KantiTts");
            customBridge = {
                warmUp: () => plugin.warmUp(),
                sayBase64: (opts) => plugin.sayBase64(opts),
                streamBase64: async (opts, onChunk) => {
                    const handle = await plugin.addListener("kantiChunk", (ev) => {
                        if (ev?.pcmBase64)
                            onChunk(ev.pcmBase64);
                    });
                    try {
                        return await plugin.streamBase64(opts);
                    }
                    finally {
                        await handle.remove();
                    }
                },
                speak: (opts) => plugin.speak(opts),
                stop: () => plugin.stop(),
            };
            return customBridge;
        }
    }
    catch {
        // Host environment without @capacitor/core
    }
    throw new KantiError("PLUGIN_UNAVAILABLE", "KantiTts Capacitor plugin is not registered.");
}
export async function warmUp() {
    const bridge = await resolveBridge();
    await serialize(() => bridge.warmUp());
}
export async function say(text, options) {
    validateText(text);
    const { seed, speed } = settings(options);
    const bridge = await resolveBridge();
    return serialize(async () => {
        const { pcmBase64 } = await bridge.sayBase64({ text, seed, speed });
        if (!pcmBase64) {
            throw new KantiError("SYNTHESIS_FAILED", "Kanti Tiny produced no speech for the input text.");
        }
        return bytesToInt16LE(decodeBase64(pcmBase64));
    });
}
export async function sayWav(text, options) {
    const pcm = await say(text, options);
    return encodeWav(pcm, sampleRate);
}
export async function stream(text, onSamples, options) {
    validateText(text);
    const { seed, speed } = settings(options);
    const bridge = await resolveBridge();
    return serialize(async () => {
        const { samples } = await bridge.streamBase64({ text, seed, speed }, (b64) => {
            const pcm = bytesToInt16LE(decodeBase64(b64));
            if (pcm.length > 0)
                onSamples(pcm);
        });
        if (samples <= 0) {
            throw new KantiError("SYNTHESIS_FAILED", "Kanti Tiny produced no speech for the input text.");
        }
        return samples;
    });
}
export async function speak(text, options) {
    validateText(text);
    const { seed, speed } = settings(options);
    const bridge = await resolveBridge();
    return serialize(() => bridge.speak({ text, seed, speed }));
}
export async function stop() {
    const bridge = await resolveBridge();
    await bridge.stop();
}
export const KantiTts = {
    sampleRate,
    defaultSeed,
    warmUp,
    say,
    sayWav,
    stream,
    speak,
    stop,
};
