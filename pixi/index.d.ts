import type { Container } from "pixi.js"
import type { Voice, VoiceOptions } from "kanti-tts-player"
export type { Voice }

/**
 * A voice for one Container or Sprite. The container emits "loudness" (0 to 1, on every frame) and "speaking".
 * The voice stops when the container leaves its parent or is destroyed.
 */
export function voiceFor(container: Container, options?: Pick<VoiceOptions, "onSpeaking" | "onLevel">): Voice

declare global {
  namespace PixiMixins {
    interface ContainerEvents<C extends Container> {
      /** The loudness of the voice, 0 to 1, on every frame. */
      loudness: [level: number]
      speaking: [speaking: boolean]
    }
  }
}
