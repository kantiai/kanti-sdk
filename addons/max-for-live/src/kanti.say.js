// Kanti Voice for Max. Messages: say TEXT, stop. Outlets: to play~, sentence that starts, bang at the end.
inlets = 1;
outlets = 3;
const WASM = "@WASM@";
const RATE = 24000, SEED = 0x5EED1234;
let voice, chunks, buffers = [], queue = [], ready = null, timer = null, turn = 0;

function start() {
  const abc = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", at = {}, out = [];
  for (let i = 0; i < 64; i++) at[abc[i]] = i;
  for (let i = 0, bits = 0, n = 0; i < WASM.length && WASM[i] !== "="; i++) {
    bits = (bits << 6) | at[WASM[i]]; n += 6;
    if (n >= 8) { n -= 8; out.push((bits >> n) & 255); bits &= (1 << n) - 1; }
  }
  const on_pcm = (ptr, n) => { chunks.push(new Int16Array(voice.memory.buffer, ptr, n).slice()); return 0; };
  voice = new WebAssembly.Instance(new WebAssembly.Module(new Uint8Array(out)), { env: { on_pcm } }).exports;
  voice.kanti_init();
}

function pcm(text) {
  if (!voice) start();
  const utf8 = unescape(encodeURIComponent(text)), cap = voice.kanti_text_cap();
  const bytes = Uint8Array.from(utf8.slice(0, cap), c => c.charCodeAt(0));
  new Uint8Array(voice.memory.buffer, voice.kanti_text_buf(), bytes.length).set(bytes);
  chunks = [];
  const err = voice.kanti_say(bytes.length, SEED);
  if (err < 0) throw new Error("Kanti Voice could not read: " + text);
  const all = new Int16Array(chunks.reduce((n, c) => n + c.length, 0));
  let n = 0;
  for (const c of chunks) { all.set(c, n); n += c.length; }
  return all;
}

// One sentence at a time, so that a long text starts at once.
function sentences(text) {
  return text.replace(/\s+/g, " ").split(/(?<=[.!?]["')\]]*)(?<!\b(?:Dr|Mr|Mrs|Ms|St|Prof|Jr|Sr|vs|No)\.) (?=["'(\[]*[A-Z0-9])/)
    .map(s => s.trim()).filter(s => /[\p{L}\p{N}]/u.test(s));
}

function use(a, b) { buffers = [a, b]; }

function make(slot) {
  const line = queue.shift();
  if (!line) return null;
  const sound = pcm(line), b = new Buffer(buffers[slot]);
  b.send("sizeinsamps", sound.length);
  b.poke(1, 0, Array.from(sound, v => v / 32768));
  return { slot, line, length: b.length(), ms: sound.length / RATE * 1000 };
}

function play(part) {
  outlet(1, part.line);
  outlet(0, "set", buffers[part.slot]);
  outlet(0, "start", 0, part.length, part.ms); // The last number keeps the pitch right at every sample rate.
  const mine = turn;
  ready = null;
  timer = setTimeout(() => {
    if (mine !== turn) return;
    if (ready) play(ready);
    else outlet(2, "bang");
  }, part.ms);
  setTimeout(() => { if (mine === turn) ready = make(1 - part.slot); }, 1);
}

function say(...words) {
  stop();
  if (!buffers.length) return;
  queue = sentences(words.join(" "));
  const first = make(0);
  if (first) play(first);
}
function text(...words) { say(...words); } // What a textedit box sends.

function stop() {
  turn++;
  queue = [];
  ready = null;
  clearTimeout(timer);
  outlet(0, "stop");
}

if (typeof module !== "undefined") module.exports = { pcm, sentences };
