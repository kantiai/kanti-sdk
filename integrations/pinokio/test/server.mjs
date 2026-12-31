// Starts the server and compares all 50 reference sentences, sample for sample.
import assert from 'node:assert/strict'
import {spawn} from 'node:child_process'
import {once} from 'node:events'
import {readFileSync} from 'node:fs'
import {fileURLToPath} from 'node:url'

const root = new URL('../', import.meta.url)
const lines = name => readFileSync(new URL('test/' + name, root), 'utf8').trim().split(/\r?\n/)
const server = spawn(process.execPath, ['server.mjs'], {cwd: fileURLToPath(root), env: {...process.env, PORT: '0'}, stdio: ['ignore', 'pipe', 'inherit']})
try {
  const [text] = await once(server.stdout, 'data')
  const url = String(text).match(/http:\/\/\S+/)[0]
  assert.match(await (await fetch(url)).text(), /v1\/audio\/speech/)
  const speak = input => fetch(url + '/v1/audio/speech', {method: 'POST', body: JSON.stringify({input})})
  assert.equal((await speak(' ')).status, 400)
  const expected = lines('expected.txt')
  for (const [i, sentence] of lines('sentences.txt').entries()) {
    const pcm = Buffer.from(await (await speak(sentence)).arrayBuffer()).subarray(44)
    let sum = 2166136261
    for (const byte of pcm) sum = Math.imul(sum ^ byte, 16777619)
    assert.equal(`${i + 1} ${pcm.length / 2} ${sum >>> 0}`, expected[i])
  }
  console.log('50 of 50 sentences match sample for sample')
} finally {
  server.kill()
}
