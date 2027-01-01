import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import {say, stream, wav, KantiError, sampleRate} from 'kanti-tts'
import {proof, check, total} from './check.mjs'

const load = name => readFileSync(new URL('../../test/' + name + '.txt', import.meta.url), 'utf8').trim().split(/\r?\n/)
const lines = load('sentences'), expected = load('expected')
assert.equal(sampleRate, 24000)
console.log(await proof(say, lines, expected))
const speeds = load('speed').map(row => row.split(' '))
assert.equal(speeds.length, 50)
for (const [line, speed, ...rest] of speeds)
  assert.equal(total(await say(lines[line - 1], {speed: Number(speed)})), rest.join(' '), line + ' at ' + speed)
assert.deepEqual(await say(lines[0], {speed: 9}), await say(lines[0], {speed: 2}))
assert.deepEqual(await say(lines[0], {speed: 0}), await say(lines[0], {speed: 0.5}))
check(await say(lines[0], {speed: 1}), expected[0])
check(await say(lines[0], {seed: 0x5eed1234}), expected[0])
for (const speed of ['fast', null, NaN]) await assert.rejects(say('hi', {speed}), TypeError)
console.log('50/50 lines at five speeds')
for (const invalid of ['', '   ', null, 'hi\0bye']) {
  await assert.rejects(say(invalid), e => e instanceof KantiError && e.code === 'TEXT')
}
for (const seed of [-1, null, {seed: -1}]) await assert.rejects(say('hi', seed), {code: 'SEED'})
await assert.rejects(stream('Hello.', () => { throw new Error("stop") }), /stop/)
const [a, b] = await Promise.all([say(lines[0]), say(lines[1])])
check(a, expected[0])
check(b, expected[1])
const parts = []
await stream(lines[0], block => parts.push(block))
assert(parts.length > 1)
assert.deepEqual(Int16Array.from(parts.flatMap(p => Array.from(p))), a)
assert.notDeepEqual(await say(lines[0], 0), a)
assert.equal(wav(a).length, 44 + a.length * 2)
const long = await say("Hello world. ".repeat(120))
assert(long.length > 90 * (await say("Hello world.")).length)
console.log("validation, recovery, queue, streaming, seed, WAV and long text passed")
