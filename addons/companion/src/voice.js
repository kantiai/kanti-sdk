// The voice: one WebAssembly file, 24 kHz mono. The speech is made here, in Companion.
import { spawn } from 'node:child_process'
import { mkdtemp, rm, writeFile } from 'node:fs/promises'
import { tmpdir } from 'node:os'
import { join } from 'node:path'

export async function loadVoice(bytes) {
	let sound = []
	const { instance } = await WebAssembly.instantiate(bytes, {
		env: {
			on_pcm(at, n) {
				sound.push(Buffer.from(instance.exports.memory.buffer.slice(at, at + n * 2)))
				return 0
			},
		},
	})
	const x = instance.exports
	x.kanti_init()
	return (text) => {
		sound = []
		const utf8 = Buffer.from(text)
		new Uint8Array(x.memory.buffer, x.kanti_text_buf(), utf8.length).set(utf8)
		x.kanti_say(utf8.length, 0x5eed1234)
		return Buffer.concat(sound)
	}
}

export function pieces(text) {
	const out = []
	for (const line of text.split(/\n+/)) {
		for (let s of line.replace(/\s+/g, ' ').trim().split(/(?<=[.!?])(?<!\b(?:Mr|Mrs|Ms|Dr|Prof|St|Mt|Rev|[A-Z])\.) (?=["'“‘(]?[A-Z0-9])/)) {
			while (s.length > 300) {
				const cut = s.lastIndexOf(' ', 300)
				out.push(s.slice(0, cut > 0 ? cut : 300))
				s = s.slice(cut > 0 ? cut : 300)
			}
			out.push(s)
		}
	}
	return out.filter((s) => /[\p{L}\p{N}]/u.test(s))
}

export function wav(pcm) {
	const h = Buffer.alloc(44)
	h.write('RIFF')
	h.writeUInt32LE(36 + pcm.length, 4)
	h.write('WAVEfmt ', 8)
	h.writeUInt32LE(16, 16)
	h.writeUInt16LE(1, 20)
	h.writeUInt16LE(1, 22)
	h.writeUInt32LE(24000, 24)
	h.writeUInt32LE(48000, 28)
	h.writeUInt16LE(2, 32)
	h.writeUInt16LE(16, 34)
	h.write('data', 36)
	h.writeUInt32LE(pcm.length, 40)
	return Buffer.concat([h, pcm])
}

const PLAYERS = {
	darwin: [['afplay']],
	win32: [['powershell', '-NoProfile', '-Command', '(New-Object Media.SoundPlayer $env:KANTI_WAV).PlaySync()']],
	linux: [['paplay'], ['pw-play'], ['aplay', '-q']],
}

// Plays one line after the other. changed(true or false) tells when the voice starts and ends.
export class Speaker {
	constructor(voice, { changed, failed, player }) {
		Object.assign(this, { voice, changed, failed, player, turn: 0, line: Promise.resolve(), waiting: 0 })
	}

	say(text, wait) {
		if (!wait) this.stop()
		const turn = this.turn
		this.waiting++
		this.line = this.line.then(async () => {
			for (const piece of pieces(text)) {
				if (turn !== this.turn) break
				this.changed(true)
				await this.play(wav(this.voice(piece)), turn)
			}
		})
			.catch((e) => this.failed(e))
			.finally(() => --this.waiting || this.changed(false))
	}

	stop() {
		this.turn++
		this.child?.kill()
	}

	async play(bytes, turn) {
		const folder = await mkdtemp(join(tmpdir(), 'kanti-'))
		const file = join(folder, 'line.wav')
		try {
			await writeFile(file, bytes)
			let problem = new Error('There is no sound player on this computer. Install pulseaudio-utils or alsa-utils.')
			for (const [name, ...options] of this.player ? [this.player.split(' ')] : (PLAYERS[process.platform] ?? PLAYERS.linux)) {
				if (turn !== this.turn) return
				problem = await new Promise((done) => {
					this.child = spawn(name, process.platform === 'win32' && !this.player ? options : [...options, file], {
						stdio: ['ignore', 'ignore', 'pipe'],
						windowsHide: true,
						env: { ...process.env, KANTI_WAV: file },
					})
					let words = ''
					this.child.stderr.on('data', (d) => (words += d))
					this.child.on('error', done)
					this.child.on('close', (code) => done(code && turn === this.turn ? new Error(`${name}: ${words.trim() || code}`) : null))
				})
				if (!problem) return
			}
			throw problem
		} finally {
			await rm(folder, { recursive: true, force: true })
		}
	}
}
