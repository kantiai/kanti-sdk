export type KantiVoice = {
  /** Make the line and play it. Resolves when it has been heard. Call it after a click, tap or key press. */
  speak(text: string, seed?: number): Promise<void>
  /** Stop at once. The loudness goes to 0. */
  stop(): void
  /** 24000 Hz mono samples, without playing them. */
  say(text: string, seed?: number): Promise<Int16Array>
  stream(text: string, onSamples: (part: Int16Array) => void, seed?: number): Promise<void>
  readonly sampleRate: 24000
}
/** A voice with a callback for the loudness, 0 to 1, on every frame. */
export function attach(loudness?: (level: number) => void): KantiVoice
export function say(text: string, seed?: number): Promise<Int16Array>
/** The bytes of a WAV file. */
export function wav(samples: Int16Array): Uint8Array
export const sampleRate: 24000
/** A voice for one scene. The scene gets a "loudness" event, and the voice stops when the scene shuts down. */
export function forScene(scene: { events: { emit(name: string, ...args: any[]): any; once(name: string, fn: (...args: any[]) => void): any } }): KantiVoice
declare const Kanti: { say: typeof say; wav: typeof wav; attach: typeof attach; forScene: typeof forScene; sampleRate: 24000 }
export default Kanti
