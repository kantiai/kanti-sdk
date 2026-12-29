"use strict";
/**
 * Elgato Stream Deck SDK v2 Node.js plugin for Kanti Tiny.
 * Synthesizes configured key phrases offline in WebAssembly and plays audio on keyDown.
 */
const crypto = require("node:crypto");
const fs = require("node:fs");
const net = require("node:net");
const os = require("node:os");
const path = require("node:path");
const { spawn } = require("node:child_process");

const SAMPLE_RATE = 24000;
const DEFAULT_SEED = 0x5EED1234;

class KantiEmptyTextError extends Error {
  constructor(msg = "Text to speak must not be empty.") {
    super(msg);
    this.name = "KantiEmptyTextError";
  }
}

function encodeWav(pcm) {
  const dataBytes = pcm.length * 2;
  const buf = Buffer.allocUnsafe(44 + dataBytes);
  buf.write("RIFF", 0, "ascii");
  buf.writeUInt32LE(36 + dataBytes, 4);
  buf.write("WAVEfmt ", 8, "ascii");
  buf.writeUInt32LE(16, 16);
  buf.writeUInt16LE(1, 20);
  buf.writeUInt16LE(1, 22);
  buf.writeUInt32LE(SAMPLE_RATE, 24);
  buf.writeUInt32LE(SAMPLE_RATE * 2, 28);
  buf.writeUInt16LE(2, 32);
  buf.writeUInt16LE(16, 34);
  buf.write("data", 36, "ascii");
  buf.writeUInt32LE(dataBytes, 40);
  for (let i = 0; i < pcm.length; i++) buf.writeInt16LE(pcm[i], 44 + i * 2);
  return buf;
}

class KantiStreamDeckEngine {
  constructor(wasmPath) {
    this.sampleRate = SAMPLE_RATE;
    this.defaultSeed = DEFAULT_SEED;
    const resolved = wasmPath || path.join(__dirname, "..", "wasm", "kanti.wasm");
    const mod = new WebAssembly.Module(fs.readFileSync(resolved));
    this._chunks = null;
    this._mem = null;
    const self = this;
    const inst = new WebAssembly.Instance(mod, {
      env: {
        on_pcm(ptr, n) {
          if (!self._chunks) return 0;
          const copy = new Int16Array(n);
          copy.set(new Int16Array(self._mem.buffer, ptr, n));
          self._chunks.push(copy);
          return 0;
        },
      },
    });
    this._exp = inst.exports;
    this._mem = this._exp.memory;
    this._textPtr = this._exp.kanti_text_buf();
    this._textCap = this._exp.kanti_text_cap();
    this._exp.kanti_init();
    this._proc = null;
  }

  say(text, seed = DEFAULT_SEED) {
    if (typeof text !== "string" || !text.trim()) throw new KantiEmptyTextError();
    const enc = new TextEncoder();
    const full = enc.encode(text);
    const parts = [];
    if (full.length <= this._textCap) {
      parts.push(full);
    } else {
      let start = 0;
      while (start < text.length) {
        let end = Math.min(text.length, start + Math.floor(this._textCap / 2));
        while (end < text.length && enc.encode(text.slice(start, end)).length < this._textCap - 4096) {
          end = Math.min(text.length, end + 1024);
        }
        if (end < text.length) {
          const sp = text.lastIndexOf(" ", end);
          if (sp > start) end = sp + 1;
        }
        const b = enc.encode(text.slice(start, end));
        if (b.length) parts.push(b);
        start = end;
      }
    }
    this._chunks = [];
    try {
      for (const bytes of parts) {
        new Uint8Array(this._mem.buffer, this._textPtr, bytes.length).set(bytes);
        const rc = this._exp.kanti_say(bytes.length, seed >>> 0);
        if (rc === -2) throw new KantiEmptyTextError();
        if (rc < 0) throw new Error(`Synthesis failed (${rc})`);
      }
      let total = 0;
      for (const c of this._chunks) total += c.length;
      const out = new Int16Array(total);
      let off = 0;
      for (const c of this._chunks) { out.set(c, off); off += c.length; }
      return out;
    } finally {
      this._chunks = null;
    }
  }

  sayWav(text, seed = DEFAULT_SEED) {
    return encodeWav(this.say(text, seed));
  }

  stop() {
    if (this._proc) {
      try { this._proc.kill("SIGTERM"); } catch (_) {}
      this._proc = null;
    }
  }

  speak(text, seed = DEFAULT_SEED) {
    this.stop();
    const wav = this.sayWav(text, seed);
    const tmp = path.join(os.tmpdir(), `kanti-sd-${Date.now()}.wav`);
    fs.writeFileSync(tmp, wav);
    const [cmd, args] = process.env.KANTI_AUDIO_PLAYER
      ? [process.env.KANTI_AUDIO_PLAYER, [tmp]]
      : process.platform === "darwin"
        ? ["afplay", [tmp]]
        : ["powershell", ["-NoProfile", "-Command", `(New-Object System.Media.SoundPlayer '${tmp.replace(/'/g, "''")}').PlaySync()`]];
    const proc = spawn(cmd, args, { stdio: "ignore" });
    this._proc = proc;
    const cleanup = () => {
      if (this._proc === proc) this._proc = null;
      try { fs.unlinkSync(tmp); } catch (_) {}
    };
    proc.on("exit", cleanup);
    proc.on("error", cleanup);
  }
}

/** Minimal zero-dependency RFC 6455 loopback client so Node 20 (Stream Deck 6.5+) works without global WebSocket. */
function connectWsLoopback(port, onOpen, onMessage) {
  if (typeof WebSocket !== "undefined") {
    const ws = new WebSocket(`ws://127.0.0.1:${port}`);
    ws.addEventListener("open", () => onOpen((txt) => ws.send(txt)));
    ws.addEventListener("message", (ev) => onMessage(String(ev.data)));
    return;
  }
  const key = crypto.randomBytes(16).toString("base64");
  const sock = net.createConnection({ host: "127.0.0.1", port: Number(port) });
  let upgraded = false;
  let buf = Buffer.alloc(0);

  function sendText(str) {
    const payload = Buffer.from(str, "utf8");
    const mask = crypto.randomBytes(4);
    let header;
    if (payload.length < 126) {
      header = Buffer.alloc(6);
      header[0] = 0x81;
      header[1] = 0x80 | payload.length;
      mask.copy(header, 2);
    } else if (payload.length < 65536) {
      header = Buffer.alloc(8);
      header[0] = 0x81;
      header[1] = 0x80 | 126;
      header.writeUInt16BE(payload.length, 2);
      mask.copy(header, 4);
    } else {
      header = Buffer.alloc(14);
      header[0] = 0x81;
      header[1] = 0x80 | 127;
      header.writeBigUInt64BE(BigInt(payload.length), 2);
      mask.copy(header, 10);
    }
    const masked = Buffer.allocUnsafe(payload.length);
    for (let i = 0; i < payload.length; i++) masked[i] = payload[i] ^ mask[i & 3];
    sock.write(Buffer.concat([header, masked]));
  }

  sock.on("connect", () => {
    sock.write(
      `GET / HTTP/1.1\r\nHost: 127.0.0.1:${port}\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: ${key}\r\nSec-WebSocket-Version: 13\r\n\r\n`
    );
  });

  sock.on("data", (chunk) => {
    buf = Buffer.concat([buf, chunk]);
    if (!upgraded) {
      const idx = buf.indexOf("\r\n\r\n");
      if (idx < 0) return;
      upgraded = true;
      buf = buf.subarray(idx + 4);
      onOpen(sendText);
    }
    while (buf.length >= 2) {
      const opcode = buf[0] & 0x0f;
      const masked = (buf[1] & 0x80) !== 0;
      let len = buf[1] & 0x7f;
      let off = 2;
      if (len === 126) {
        if (buf.length < 4) return;
        len = buf.readUInt16BE(2);
        off = 4;
      } else if (len === 127) {
        if (buf.length < 10) return;
        len = Number(buf.readBigUInt64BE(2));
        off = 10;
      }
      if (masked) off += 4;
      if (buf.length < off + len) return;
      let payload = buf.subarray(off, off + len);
      if (masked) {
        const m = buf.subarray(off - 4, off);
        const unmasked = Buffer.allocUnsafe(len);
        for (let i = 0; i < len; i++) unmasked[i] = payload[i] ^ m[i & 3];
        payload = unmasked;
      }
      buf = buf.subarray(off + len);
      if (opcode === 0x1) onMessage(payload.toString("utf8"));
      else if (opcode === 0x8) sock.end();
    }
  });
}

function connectStreamDeck() {
  const args = process.argv.slice(2);
  let port = null, uuid = null, registerEvent = null;
  for (let i = 0; i < args.length; i += 2) {
    if (args[i] === "-port") port = args[i + 1];
    if (args[i] === "-pluginUUID") uuid = args[i + 1];
    if (args[i] === "-registerEvent") registerEvent = args[i + 1];
  }
  if (!port || !uuid || !registerEvent) return;
  const engine = new KantiStreamDeckEngine();
  connectWsLoopback(
    port,
    (send) => {
      send(JSON.stringify({ event: registerEvent, uuid }));
    },
    (data) => {
      let msg;
      try { msg = JSON.parse(data); } catch (_) { return; }
      if (msg.event === "keyDown") {
        if (msg.action === "com.kantiai.kanti-tts.stop") {
          engine.stop();
        } else if (msg.action === "com.kantiai.kanti-tts.speak-phrase") {
          const phrase = (msg.payload && msg.payload.settings && msg.payload.settings.phrase) || "Mic check, live on air.";
          try { engine.speak(phrase); } catch (_) {}
        }
      }
    }
  );
}

if (require.main === module) {
  connectStreamDeck();
}

module.exports = { KantiStreamDeckEngine, KantiEmptyTextError, SAMPLE_RATE, DEFAULT_SEED };
