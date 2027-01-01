export type KantiErrorCode =
  | "EMPTY_TEXT"
  | "SYNTHESIS_FAILED"
  | "AUDIO_ERROR"
  | "PLUGIN_UNAVAILABLE";

export class KantiError extends Error {
  public readonly code: KantiErrorCode;

  constructor(code: KantiErrorCode, message: string) {
    super(message);
    this.name = "KantiError";
    this.code = code;
  }
}

/** The last argument is a seed or these options. */
export interface KantiSpeechOptions {
  /** Unsigned 32-bit integer. The same seed gives the same samples. */
  seed?: number;
  /** From 0.5 (half as fast) to 2 (twice as fast). The normal speed is 1. Values beyond that range are held at its ends. */
  speed?: number;
}

export interface KantiSayOptions extends KantiSpeechOptions {
  text: string;
}

export interface KantiNativeBridge {
  warmUp(): Promise<void>;
  sayBase64(options: { text: string; seed: number; speed: number }): Promise<{ pcmBase64: string }>;
  streamBase64(
    options: { text: string; seed: number; speed: number },
    onChunk: (pcmBase64: string) => void
  ): Promise<{ samples: number }>;
  speak(options: { text: string; seed: number; speed: number }): Promise<void>;
  stop(): Promise<void>;
}
