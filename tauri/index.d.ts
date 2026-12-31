/**
 * Speak a text through the speakers of the computer. It needs no click and works while the window is hidden.
 * A line that is still playing stops first. Resolves with true when the line was heard to its end, with false when it was stopped.
 */
export function speak(text: string, seed?: number): Promise<boolean>
/** Stop at once. */
export function stop(): Promise<void>
/** 0 is silent, 1 is normal. It also changes the line that is playing. */
export function setVolume(volume: number): Promise<void>
/** The bytes of a WAV file, 24 kHz mono, without playing it. */
export function wav(text: string, seed?: number): Promise<Uint8Array>
