import { InstanceBase, InstanceStatus } from '@companion-module/base'
import data from '../voice/data.js'
import { loadVoice, Speaker } from './voice.js'

export const UpgradeScripts = []

export default class KantiVoice extends InstanceBase {
	async init(config) {
		this.setActionDefinitions({
			say: {
				name: 'Say',
				options: [
					{ id: 'text', type: 'textinput', label: 'Line', default: 'You are on in two minutes.', useVariables: true },
					{ id: 'wait', type: 'checkbox', label: 'Wait for the line before', default: false },
				],
				callback: ({ options }) => {
					const text = String(options.text ?? '').trim()
					if (!text) return
					this.setVariableValues({ last_line: text })
					this.speaker?.say(text, options.wait)
				},
			},
			stop: { name: 'Stop speaking', options: [], callback: () => this.speaker?.stop() },
		})
		this.setFeedbackDefinitions({
			speaking: {
				type: 'boolean',
				name: 'Speaking',
				description: 'On while the voice speaks',
				defaultStyle: { bgcolor: 0x34d399, color: 0x111827 },
				options: [],
				callback: () => !!this.speaking,
			},
		})
		this.setVariableDefinitions({ speaking: { name: 'The voice is speaking' }, last_line: { name: 'The last line' } })
		this.setVariableValues({ speaking: false, last_line: '' })
		await this.configUpdated(config)
	}

	async configUpdated(config) {
		this.speaker?.stop()
		try {
			const voice = await loadVoice(Buffer.from(data, 'base64'))
			this.speaker = new Speaker(voice, {
				player: config.player?.trim(),
				changed: (speaking) => {
					if (speaking) this.updateStatus(InstanceStatus.Ok)
					this.speaking = speaking
					this.setVariableValues({ speaking })
					this.checkFeedbacks('speaking')
				},
				failed: (e) => {
					this.log('error', e.message)
					this.updateStatus(InstanceStatus.UnknownError, e.message)
				},
			})
			this.updateStatus(InstanceStatus.Ok)
		} catch (e) {
			this.updateStatus(InstanceStatus.UnknownError, e.message)
		}
	}

	async destroy() {
		this.speaker?.stop()
	}

	getConfigFields() {
		return [
			{
				type: 'textinput',
				id: 'player',
				label: 'Sound player (leave empty)',
				tooltip: 'A program that plays a WAV file, for example: aplay -q -D plughw:1',
				width: 12,
				default: '',
			},
		]
	}
}
