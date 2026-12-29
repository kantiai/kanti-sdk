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

export interface KantiSayOptions {
  text: string;
  seed?: number;
}

export interface KantiNativeBridge {
  warmUp(): Promise<void>;
  sayBase64(options: { text: string; seed: number }): Promise<{ pcmBase64: string }>;
  streamBase64(
    options: { text: string; seed: number },
    onChunk: (pcmBase64: string) => void
  ): Promise<{ samples: number }>;
  speak(options: { text: string; seed: number }): Promise<void>;
  stop(): Promise<void>;
}
