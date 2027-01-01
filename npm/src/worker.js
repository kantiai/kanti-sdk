// Probe the exact integer dot instructions used by these builds.
// No relaxed floating point operations are needed.
function voiceTier() {
  const supports = bytes => WebAssembly.validate(new Uint8Array(bytes))
  const header = [0,97,115,109,1,0,0,0]
  if (supports([...header,1,8,1,96,3,123,123,123,1,123,3,2,1,0,10,13,1,11,0,32,0,32,1,32,2,253,147,2,11])) return 'relaxed'
  if (supports([...header,1,7,1,96,2,123,123,1,123,3,2,1,0,10,11,1,9,0,32,0,32,1,253,186,1,11])) return 'simd128'
  return 'scalar'
}

async function inflate(data) {
  const raw = atob(data)
  const bytes = new Uint8Array(raw.length)
  for (let i = 0; i < bytes.length; i++) bytes[i] = raw.charCodeAt(i)
  const input = new Blob([bytes]).stream().pipeThrough(new DecompressionStream("gzip"))
  return new Uint8Array(await new Response(input).arrayBuffer())
}

// Built into a string so bundlers cannot rewrite the worker or its URLs.
async function run(listen, send) {
  const {at, data} = VOICE_BUILDS[voiceTier()]
  const weights = await inflate("VOICE_BASE64")
  const code = await inflate(data)
  const wasm = new Uint8Array(code.length + weights.length)
  wasm.set(code.subarray(0, at))
  wasm.set(weights, at)
  wasm.set(code.subarray(at), at + weights.length)
  let block, used
  function flush() {
    if (used) {
      const part = block.subarray(0, used)
      send(part, [part.buffer])
    }
    block = new Int16Array(4800)
    used = 0
  }
  function pcm(ptr, count) {
    if (used + count > block.length) flush()
    block.set(new Int16Array(x.memory.buffer, ptr, count), used)
    used += count
    if (used === block.length) flush()
  }
  const {instance} = await WebAssembly.instantiate(wasm, {env: {pcm}})
  const x = instance.exports
  x.voice_init()
  listen(({text, seed, speed = 1}) => {
    try {
      const bytes = new TextEncoder().encode(text)
      const start = x.__heap_base.value
      const need = start + bytes.length + 1 - x.memory.buffer.byteLength
      if (need > 0) x.memory.grow(Math.ceil(need / 65536))
      const view = new Uint8Array(x.memory.buffer, start)
      view.set(bytes)
      view[bytes.length] = 0
      used = 0
      block = new Int16Array(1536)
      x.voice_speed(speed)
      if (x.render(start, seed)) throw new Error("No speech. Enter English text.")
      flush()
      send(null)
    } catch (err) {
      send(String(err.message))
    }
  })
}
