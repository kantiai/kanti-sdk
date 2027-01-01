export const sampleRate: 24000
export class KantiError extends Error {
  readonly code: "TEXT" | "SEED" | "WORKER" | "SYNTHESIS" | "GESTURE" | "AUDIO"
  constructor(code: KantiError["code"], message: string)
}
export interface SpeechOptions {
  /** Unsigned 32-bit integer. The same seed gives the same samples. */
  seed?: number
  /** From 0.5 (half as fast) to 2 (twice as fast). The normal speed is 1. Values beyond that range are held at its ends. */
  speed?: number
}
export function stream(text: string, onSamples: (part: Int16Array) => void, options?: number | SpeechOptions): Promise<void>
export function say(text: string, options?: number | SpeechOptions): Promise<Int16Array>
export function speak(text: string, options?: number | SpeechOptions): Promise<void>
export function wav(samples: Int16Array): Uint8Array
