import type { AudioListener } from "three"
import { PositionalAudio } from "three"

export interface KantiVoiceOptions {
  /** True when a line starts, false when it ends or is stopped. */
  onSpeaking?: (speaking: boolean) => void
  /** The loudness now, 0 to 1, on every frame. You can also read `voice.level` in your render loop. */
  onLevel?: (level: number) => void
}

/**
 * A voice with a place in the scene. Add it to an object and the sound moves with it.
 * It is a Three.js PositionalAudio, so `setRefDistance`, `setVolume` and `setFilter` work.
 */
export class KantiVoice extends PositionalAudio {
  constructor(listener: AudioListener, options?: KantiVoiceOptions)
  /**
   * Speak a text. A line that is still playing stops first.
   * Resolves with true when the line was heard to its end, with false when it was stopped.
   * Rejects with an error whose code is GESTURE when the browser wants a click first.
   */
  speak(text: string, seed?: number): Promise<boolean>
  /** Speak, or stop when it is speaking. */
  toggle(text: string, seed?: number): Promise<boolean>
  stop(): this
  readonly speaking: boolean
  /** The loudness now, 0 to 1. */
  readonly level: number
}
