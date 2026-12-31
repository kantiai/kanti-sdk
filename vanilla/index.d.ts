export { say, stream, wav, sampleRate, KantiError } from "kanti-tts"

export interface VoiceOptions {
  /** True when a line starts, false when it ends or is stopped. */
  onSpeaking?: (speaking: boolean) => void
  /** The loudness now, 0 to 1, on every frame. Move a mouth with it. */
  onLevel?: (level: number) => void
  /** Where the sound goes, for example a GainNode. Without it, the speakers. */
  output?: AudioNode
}

export interface Voice {
  /**
   * Speak a text. A line that is still playing stops first. Put an empty line between paragraphs of a long text.
   * Resolves with true when the line was heard to its end, with false when it was stopped.
   * Rejects with a KantiError. The code is GESTURE when the browser wants a click first.
   */
  speak(text: string, seed?: number): Promise<boolean>
  /** Stop at once. */
  stop(): void
  /** Speak, or stop when it is speaking. */
  toggle(text: string, seed?: number): Promise<boolean>
  readonly speaking: boolean
  /** The loudness now, 0 to 1. Read it in your own render loop. */
  readonly level: number
}

/** One voice says one line at a time. Make one for each character. */
export function createVoice(options?: VoiceOptions): Voice

/**
 * The words of an article, ready for `speak`: headings, paragraphs, lists and table cells.
 * It leaves out code blocks, navigation, buttons and anything with `aria-hidden` or `data-kanti-skip`.
 */
export function textOf(element: Element): string
