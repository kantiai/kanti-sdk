// The 50 sentences, sample for sample, and the order of lines in the speaker.
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import data from '../voice/data.js'
import { loadVoice, pieces, Speaker } from '../src/voice.js'

const here = (name) => readFileSync(new URL(name, import.meta.url))
const voice = await loadVoice(Buffer.from(data, 'base64'))
const want = String(here('expected.txt')).split('\n')
String(here('sentences.txt')).trim().split('\n').forEach((line, i) => {
	const pcm = voice(line)
	let h = 0x811c9dc5
	for (const b of pcm) h = Math.imul(h ^ b, 0x01000193) >>> 0
	assert.equal(`${i + 1} ${pcm.length / 2} ${h}`, want[i])
})
console.log('50 of 50 sentences match, sample for sample')
assert.deepEqual(pieces('One. Two!\n\n...\nThree'), ['One.', 'Two!', 'Three'])
const said = []
const s = new Speaker((t) => (said.push(t), voice(t)), { player: 'true', changed: (on) => said.push(on), failed: (e) => said.push(e.message) })
s.say('First. Second.')
s.say('Third.', true)
await s.line
assert.deepEqual(said, [true, 'First.', true, 'Second.', true, 'Third.', false])
s.player = 'kanti-no-such-player'
s.say('Loud?')
await s.line
assert.match(said.at(-2), /ENOENT/)
console.log('speaker: PASS')
