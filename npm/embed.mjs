import {readFileSync, writeFileSync} from 'node:fs'
import {gzipSync} from 'node:zlib'

// Keep the offline worker self-contained, with only one copy of the packed voice.
const header = readFileSync('../engine/kt_weights.h', 'utf8')
const [, length, values] = header.match(/kt_z\[(\d+)\]\s*=\s*\{([^}]+)\}/)
const weights = Buffer.from(values.split(',').filter(s => s.trim()).map(Number))
if (weights.length !== Number(length)) throw new Error('Unexpected packed weight length')
const pack = bytes => gzipSync(bytes, {level: 9}).toString('base64')
const builds = {}
for (const tier of ['scalar', 'simd128', 'relaxed']) {
  const wasm = readFileSync('build/' + tier + '.wasm')
  const at = wasm.indexOf(weights)
  if (at < 0) throw new Error('Packed voice missing from ' + tier)
  const code = Buffer.concat([wasm.subarray(0, at), wasm.subarray(at + weights.length)])
  builds[tier] = {at, data: pack(code)}
}
const script = readFileSync('src/worker.js', 'utf8')
  .replace('VOICE_BASE64', pack(weights))
  .replace('VOICE_BUILDS', JSON.stringify(builds))
writeFileSync('voice.js', 'export default ' + JSON.stringify(script) + '\n')
