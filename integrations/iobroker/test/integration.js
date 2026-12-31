// Installs the adapter in a real js-controller and speaks the 50 reference sentences through it.
const assert = require('node:assert/strict')
const {readFileSync} = require('node:fs')
const path = require('node:path')
const {tests} = require('@iobroker/testing')

const lines = name => readFileSync(path.join(__dirname, name), 'utf8').trim().split(/\r?\n/)

function sum(pcm) {
  let value = 2166136261
  for (const byte of pcm) value = Math.imul(value ^ byte, 16777619)
  return value >>> 0
}

tests.integration(path.join(__dirname, '..'), {
  defineAdditionalTests({suite}) {
    suite('Speech', getHarness => {
      let harness
      before(async function () {
        this.timeout(60000)
        harness = getHarness()
        await harness.changeAdapterConfig('kanti-tts', {native: {play: false}})
        await harness.startAdapterAndWait(true)
      })

      it('says all 50 reference sentences, sample for sample', async function () {
        this.timeout(60000)
        const expected = lines('expected.txt')
        for (const [i, text] of lines('sentences.txt').entries()) {
          const answer = await new Promise(done => harness.sendTo('kanti-tts.0', 'say', {text}, done))
          assert.match(answer.url, /^\/kanti-tts\.0\.files\/say\.wav\?\d+$/)
          const {file} = await harness.objects.readFile('kanti-tts.0.files', 'say.wav')
          const pcm = file.subarray(44)
          assert.equal(`${i + 1} ${pcm.length / 2} ${sum(pcm)}`, expected[i])
        }
      })

      it('speaks when the state changes, and confirms it', async function () {
        this.timeout(10000)
        await harness.states.setStateAsync('kanti-tts.0.say', {val: 'The front door is open.', ack: false})
        for (let i = 0; i < 80; i++) {
          if ((await harness.states.getStateAsync('kanti-tts.0.say')).ack) return
          await new Promise(done => setTimeout(done, 100))
        }
        assert.fail('not confirmed')
      })

      it('answers an empty text with an error', async () => {
        const answer = await new Promise(done => harness.sendTo('kanti-tts.0', 'say', {text: ' '}, done))
        assert.ok(answer.error)
      })
    })
  },
})
