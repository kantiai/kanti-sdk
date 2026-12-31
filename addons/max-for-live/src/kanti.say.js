// Kanti Voice for Max. Messages: say "TEXT", stop. The right inlet gets the bang of line~ when it has reached the end.
// Outlets: the buffer for play~, the way through it for line~, the sentence that starts, a bang at the end.
inlets = 2;
outlets = 4;
const WASM = "@WASM@";
const RATE = 24000, SEED = 0x5EED1234;
let voice, chunks, buffers = [], queue = [], ready = null, playing = null, since = 0, turn = 0;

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
    .flatMap(s => s.match(/.{1,600}(?: |$)/g) || [s]) // A buffer holds a minute.
    .map(s => s.trim()).filter(s => /[\p{L}\p{N}]/u.test(s));
}

function use(a, b) { buffers = [a, b]; }

function make(slot) {
  const line = queue.shift();
  if (!line) return null;
  const b = new Buffer(buffers[slot]), room = b.framecount(), sound = pcm(line).subarray(0, room - 64);
  b.poke(1, 0, [...Array.from(sound, v => v / 32768), ...new Array(64).fill(0)]); // Never resize: Max does that later and wipes the sound.
  return { slot, line, length: sound.length * b.length() / room, ms: sound.length / RATE * 1000 };
}

function play(part) {
  const mine = turn;
  playing = part; ready = null; since = Date.now();
  outlet(2, part.line);
  outlet(1, 0);
  outlet(0, "set", buffers[part.slot]);
  outlet(1, part.length, part.ms); // Through the sentence in its own time: right at every sample rate.
  setTimeout(() => { if (mine === turn) ready = make(1 - part.slot); }, 30);
}

function bang() { // From line~. A jump back to the start sends one too, so look at the time.
  if (inlet !== 1 || !playing || Date.now() - since < playing.ms * 0.7) return;
  const next = ready || make(1 - playing.slot);
  playing = null;
  if (next) play(next);
  else outlet(3, "bang");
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
  ready = playing = null;
  outlet(1, 0);
}

if (typeof module !== "undefined") module.exports = { pcm, sentences };
