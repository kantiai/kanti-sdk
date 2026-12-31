import {ChangeDetectionStrategy, Component, DestroyRef, Signal, assertInInjectionContext, inject, input, output, signal} from "@angular/core"
import {createVoice, KantiError} from "kanti-tts-player"
export {textOf} from "kanti-tts-player"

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
  readonly speaking: Signal<boolean>
  readonly error: Signal<KantiError | Error | null>
}

/** One voice for one component. Call it in a field of the class. It stops when the component leaves the page. */
export function injectKanti({onLevel}: KantiOptions = {}): Kanti {
  assertInInjectionContext(injectKanti)
  const speaking = signal(false)
  const error = signal<KantiError | Error | null>(null)
  // Angular refuses to send an output while its component goes away.
  let gone = false
  const voice = createVoice({
    onSpeaking: value => speaking.set(value),
    onLevel: level => { if (!gone) onLevel?.(level) }
  })
  inject(DestroyRef).onDestroy(() => {
    gone = true
    voice.stop()
  })

  async function speak(text: string, seed?: number) {
    error.set(null)
    try { return await voice.speak(text, seed) }
    catch (e) { error.set(e as Error); return false }
  }
  async function toggle(text: string, seed?: number) {
    if (!voice.speaking) return speak(text, seed)
    voice.stop()
    return false
  }
  return {speak, stop: voice.stop, toggle, speaking: speaking.asReadonly(), error: error.asReadonly()}
}

/** A button that reads a text aloud. A second click stops it. */
@Component({
  selector: "kanti-say",
  changeDetection: ChangeDetectionStrategy.OnPush,
  template: `<button type="button" [disabled]="disabled()" [attr.data-speaking]="kanti.speaking() || null" (click)="click()">{{ kanti.speaking() ? stopLabel() : label() }}</button>`
})
export class KantiSay {
  /** What to say, or a function that returns it at the moment of the click. */
  readonly text = input.required<string | (() => string)>()
  readonly seed = input<number>()
  readonly label = input("Listen")
  /** The label while it speaks. */
  readonly stopLabel = input("Stop")
  readonly disabled = input(false)
  /** The text was heard to its end. */
  readonly ended = output<void>()
  readonly failed = output<KantiError | Error>()
  /** The loudness now, 0 to 1, on every frame. */
  readonly level = output<number>()

  protected readonly kanti = injectKanti({onLevel: level => this.level.emit(level)})

  protected async click() {
    const text = this.text()
    if (await this.kanti.toggle(typeof text === "function" ? text() : text, this.seed())) return this.ended.emit()
    const error = this.kanti.error()
    if (error) {
      console.error(error)
      this.failed.emit(error)
    }
  }
}
