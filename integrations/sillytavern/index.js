import { getPreviewString, registerTtsProvider, unregisterTtsProvider } from '../../tts/index.js';
import { sampleRate, say, wav } from './kanti/index.js';

const NAME = 'Kanti';

// One voice, three pitches. A lower rate in the WAV header plays the same speech lower and slower.
const VOICES = {
    'Kanti': 1,
    'Kanti, lower': 0.88,
    'Kanti, higher': 1.12,
};

/** Cuts a long message at sentence ends, so the first words play at once. */
function pieces(text) {
    const parts = [];
    for (const sentence of text.split(/(?<=[.!?]["'”*)]*)\s+|\n+/)) {
        if (parts.length && (parts.at(-1) + sentence).length < 160) {
            parts[parts.length - 1] += ' ' + sentence;
        } else if (sentence.trim()) {
            parts.push(sentence);
        }
    }
    return parts;
}

class KantiTtsProvider {
    settings = { voiceMap: {} };
    separator = ' . ';

    get settingsHtml() {
        return `<div>English speech, made in this browser tab. Nothing is sent anywhere.
            <a href="https://kantiai.com/?utm_source=sillytavern&utm_medium=listing" target="_blank" rel="noopener">kantiai.com</a></div>`;
    }

    async loadSettings(settings) {
        // On first use there is no voice map yet, and SillyTavern would stay silent until one is made.
        settings.voiceMap ??= { '[Default Voice]': 'Kanti' };
        Object.assign(this.settings, settings);
        await this.checkReady();
    }

    onSettingsChange() {}

    async checkReady() {
        await say('Hi.');
    }

    async onRefreshClick() {
        await this.checkReady();
    }

    async fetchTtsVoiceObjects() {
        return Object.keys(VOICES).map(name => ({ name, voice_id: name, preview_url: false, lang: 'en-US' }));
    }

    async getVoice(name) {
        if (!(name in VOICES)) {
            throw new Error(`Kanti has no voice called ${name}.`);
        }
        return { name, voice_id: name, preview_url: false, lang: 'en-US' };
    }

    async previewTtsVoice(voiceId) {
        const url = URL.createObjectURL(await this.render(getPreviewString('en-US'), voiceId));
        this.preview?.pause();
        this.preview = new Audio(url);
        this.preview.onended = () => URL.revokeObjectURL(url);
        await this.preview.play();
    }

    async render(text, voiceId) {
        const file = wav(await say(text));
        const header = new DataView(file.buffer);
        const rate = Math.round(sampleRate * VOICES[voiceId]);
        header.setUint32(24, rate, true);
        header.setUint32(28, rate * 2, true);
        return new Blob([file], { type: 'audio/wav' });
    }

    async* generateTts(text, voiceId) {
        for (const piece of pieces(text)) {
            // "..." or an emoji alone has nothing to say.
            if (/[a-z0-9]/i.test(piece)) {
                yield new Response(await this.render(piece, voiceId), { headers: { 'Content-Type': 'audio/wav' } });
            }
        }
    }

    dispose() {
        this.preview?.pause();
    }
}

registerTtsProvider(NAME, KantiTtsProvider);

export function onDisable() {
    unregisterTtsProvider(NAME);
}
