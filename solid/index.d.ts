import type { KantiError } from "kanti-tts-player"
export { textOf } from "kanti-tts-player"

export interface KantiOptions {
  /** The loudness now, 0 to 1, on every frame. */
  onLevel?: (level: number) => void
}

export interface Kanti {
  /**
   * Speak a text. A line that is still playing stops first.
   * Resolves with true when it was heard to the end, with false when it was stopped or failed. See `error`.
   */
  speak(text: string, seed?: number): Promise<boolean>
  stop(): void
  /** Speak, or stop when it is speaking. */
  toggle(text: string, seed?: number): Promise<boolean>
  speaking: () => boolean
  error: () => KantiError | Error | null
}

/** One voice for one component. It stops when the component leaves the page. */
export function createKanti(options?: KantiOptions): Kanti

export interface KantiSayProps {
  /** What to say, or a function that returns it at the moment of the click. */
  text: string | (() => string)
  seed?: number
  /** The label. Default: "Listen". */
  children?: any
  /** The label while it speaks. Default: "Stop". */
  stopLabel?: any
  id?: string
  class?: string
  title?: string
  disabled?: boolean
  /** The text was heard to its end. */
  onEnd?: () => void
  onError?: (error: KantiError | Error) => void
  onLevel?: (level: number) => void
}

/** A button that reads a text aloud. A second click stops it. */
export function KantiSay(props: KantiSayProps): any
