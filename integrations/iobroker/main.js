'use strict'

const {spawn} = require('node:child_process')
const {once} = require('node:events')
const {rm, writeFile} = require('node:fs/promises')
const {tmpdir} = require('node:os')
const {join} = require('node:path')
const {Adapter} = require('@iobroker/adapter-core')

const PLAYERS = {
  linux: ['aplay', '-q'],
  darwin: ['afplay'],
  win32: ['powershell', '-NoProfile', '-Command', '(New-Object System.Media.SoundPlayer $args[0]).PlaySync()'],
}

class Kanti extends Adapter {
  constructor(options) {
    super({...options, name: 'kanti-tts'})
    this.line = Promise.resolve()
    this.on('ready', () => this.start())
    this.on('stateChange', (id, state) => this.onState(id, state))
    this.on('message', message => this.onMessage(message))
    this.on('unload', done => this.stop(done))
  }

  async start() {
    this.voice = await import('kanti-tts')
    await this.subscribeStatesAsync('say')
    await this.setState('info.connection', true, true)
  }

  async onState(id, state) {
    if (id !== `${this.namespace}.say` || !state || state.ack || !state.val) return
    try {
      await this.speak(String(state.val))
      await this.setState('say', state.val, true)
    } catch (error) {
      this.log.warn(`"${state.val}": ${error.message}`)
    }
  }

  async onMessage({command, message, from, callback}) {
    if (command !== 'say') return
    let answer
    try {
      answer = {url: await this.speak(String(message?.text ?? message))}
    } catch (error) {
      answer = {error: error.message}
    }
    if (callback) this.sendTo(from, command, answer, callback)
  }

  /** One sentence after the other. Answers with the address of the WAV file. */
  speak(text) {
    const turn = this.line.then(() => this.make(text))
    this.line = turn.catch(() => {})
    return turn
  }

  async make(text) {
    const wav = Buffer.from(this.voice.wav(await this.voice.say(text, this.config.seed)))
    await this.writeFileAsync(`${this.namespace}.files`, 'say.wav', wav)
    const url = `/${this.namespace}.files/say.wav?${Date.now()}`
    await this.setState('url', url, true)
    if (this.config.play) await this.play(wav)
    return url
  }

  async play(wav) {
    const [program, ...options] = PLAYERS[process.platform] ?? PLAYERS.linux
    const file = join(tmpdir(), `${this.namespace}.wav`)
    await writeFile(file, wav)
    try {
      this.player = spawn(program, [...options, file], {stdio: 'ignore'})
      const [code] = await once(this.player, 'exit')
      if (code) this.log.warn(`${program} stopped with code ${code}. Is a speaker connected?`)
    } catch (error) {
      this.log.warn(`${program} did not start (${error.message}). The WAV file is ready.`)
    } finally {
      this.player = null
      await rm(file, {force: true})
    }
  }

  stop(done) {
    this.player?.kill()
    done()
  }
}

if (require.main === module) new Kanti()
else module.exports = options => new Kanti(options)
