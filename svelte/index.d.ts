import type { Component, Snippet } from "svelte"
import type { HTMLButtonAttributes } from "svelte/elements"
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
  /** Reactive. Read it as `kanti.speaking`, do not take it apart. */
  readonly speaking: boolean
  /** Reactive. */
  readonly error: KantiError | Error | null
}

/** One voice for one component. Call it while the component starts. It stops when the component leaves the page. */
export function createKanti(options?: KantiOptions): Kanti

export interface KantiSayProps extends Omit<HTMLButtonAttributes, "children" | "onerror"> {
  /** What to say, or a function that returns it at the moment of the click. */
  text: string | (() => string)
  seed?: number
  /** Default: "Listen". */
  label?: string
  /** The label while it speaks. Default: "Stop". */
  stopLabel?: string
  children?: Snippet<[speaking: boolean]>
  /** The text was heard to its end. */
  onend?: () => void
  onerror?: (error: KantiError | Error) => void
  onlevel?: (level: number) => void
}

/** A button that reads a text aloud. A second click stops it. */
export const KantiSay: Component<KantiSayProps>
