// Run the embedded worker with successively smaller WebAssembly feature sets.
// Verify selection and the reconstructed binary, then compare every PCM sample.
import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import {runInNewContext} from 'node:vm'
import source from '../voice.js'
import {check} from './check.mjs'

const read = file => readFileSync(new URL(file, import.meta.url))
const lines = read('../../test/sentences.txt').toString().trim().split(/\r?\n/)
const expected = read('../../test/expected.txt').toString().trim().split(/\r?\n/)
const reference = []
for (const tier of ['scalar', 'simd128', 'relaxed']) {
  const binary = read('../build/' + tier + '.wasm')
  if (!WebAssembly.validate(binary)) {
    console.log('Unsupported here:', tier)
    continue
  }
  const wasm = {
    validate(bytes) {
      if (tier === 'scalar' || (tier === 'simd128' && bytes.includes(147))) return false
      return WebAssembly.validate(bytes)
    },
    instantiate(bytes, imports) {
      assert.deepEqual(Buffer.from(bytes), binary)
      return WebAssembly.instantiate(bytes, imports)
    }
  }
  const run = runInNewContext(source + '\nrun', {
    WebAssembly: wasm, atob, Blob, DecompressionStream, Response, TextEncoder, Uint8Array, Int16Array
  })
  let render, parts
  await run(fn => { render = fn }, block => {
    if (typeof block === 'string') throw Error(block)
    if (block) parts.push(block)
  })
  for (const [i, text] of lines.entries()) {
    parts = []
    render({text, seed: 0x5eed1234})
    assert.equal(parts[0].length, 1536)
    const pcm = Buffer.concat(parts.map(p => Buffer.from(p.buffer, p.byteOffset, p.byteLength)))
    check(new Int16Array(pcm.buffer, pcm.byteOffset, pcm.length / 2), expected[i])
    if (tier === 'scalar') reference.push(pcm)
    else assert.deepEqual(pcm, reference[i])
  }
  console.log(tier, lines.length, 'matched')
}
