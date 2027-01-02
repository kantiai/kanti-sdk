// The voice in the JavaScript engine that comes with macOS: no program to install, nothing to sign.
//   jsc say.js -- FOLDER FILE.wav "Your coffee is ready."    one WAV file
//   jsc say.js -- FOLDER play "Your coffee is ready."        file after file: prints each name, for kanti.sh
const [folder, file, text] = arguments

let sound = []
const env = { on_pcm(at, n) { sound.push(new Int16Array(x.memory.buffer, at, n).slice()); return 0 } }
// Two files of the same voice. The faster one needs macOS 13.3 or later.
function load(name) { return new WebAssembly.Instance(new WebAssembly.Module(read(folder + '/' + name, 'binary')), { env }).exports }
let x
try { x = load('kanti-simd.wasm') } catch { x = load('kanti.wasm') }
x.kanti_init()

function say(text) {
  sound = []
  const utf8 = unescape(encodeURIComponent(text)), put = new Uint8Array(x.memory.buffer, x.kanti_text_buf(), utf8.length)
  for (let i = 0; i < utf8.length; i++) put[i] = utf8.charCodeAt(i)
  x.kanti_say(utf8.length, 0x5EED1234)
  return sound
}

function writeWav(path, parts) {
  const size = parts.reduce((n, p) => n + p.length * 2, 0), out = new Uint8Array(44 + size), v = new DataView(out.buffer)
  const tag = (at, s) => { for (let i = 0; i < 4; i++) out[at + i] = s.charCodeAt(i) }
  tag(0, 'RIFF'); v.setUint32(4, 36 + size, true); tag(8, 'WAVE'); tag(12, 'fmt '); v.setUint32(16, 16, true)
  v.setUint16(20, 1, true); v.setUint16(22, 1, true); v.setUint32(24, 24000, true); v.setUint32(28, 48000, true)
  v.setUint16(32, 2, true); v.setUint16(34, 16, true); tag(36, 'data'); v.setUint32(40, size, true)
  let at = 44
  for (const p of parts) { out.set(new Uint8Array(p.buffer, p.byteOffset, p.length * 2), at); at += p.length * 2 }
  writeFile(path, out)
}

// Whole sentences, so a long text starts at once.
function pieces(text) {
  const out = []
  for (const line of text.split(/\n+/)) for (let s of line.replace(/\s+/g, ' ').trim().split(/(?<=[.!?])(?<!\b(?:Mr|Mrs|Ms|Dr|Prof|St|Mt|Rev|[A-Z])\.) (?=["'“‘(]?[A-Z0-9])/)) {
    if (out.length && out[out.length - 1].length + s.length < 60) { out[out.length - 1] += ' ' + s; continue }
    while (s.length > 300) { const cut = s.lastIndexOf(' ', 300); out.push(s.slice(0, cut > 0 ? cut : 300)); s = s.slice(cut > 0 ? cut : 300) }
    out.push(s)
  }
  return out.filter(s => /[a-z0-9]/i.test(s))
}

const todo = pieces(text || '')
if (!todo.length) throw 'There is no text to speak.'
if (file !== 'play') { writeWav(file, [].concat(...todo.map(say))); print(file) } else todo.forEach((s, i) => {
  const name = arguments[3] + '-' + String(i + 1).padStart(4, '0') + '.wav'
  writeWav(name, say(s))
  print(name)
})
