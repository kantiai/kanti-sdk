export type KantiErrorCode = "EMPTY_TEXT" | "SYNTHESIS_FAILED" | "AUDIO_ERROR" | "PLUGIN_UNAVAILABLE";
export declare class KantiError extends Error {
    readonly code: KantiErrorCode;
    constructor(code: KantiErrorCode, message: string);
}
export interface KantiSayOptions {
    text: string;
    seed?: number;
}
export interface KantiNativeBridge {
    warmUp(): Promise<void>;
    sayBase64(options: {
        text: string;
        seed: number;
    }): Promise<{
        pcmBase64: string;
    }>;
    streamBase64(options: {
        text: string;
        seed: number;
    }, onChunk: (pcmBase64: string) => void): Promise<{
        samples: number;
    }>;
    speak(options: {
        text: string;
        seed: number;
    }): Promise<void>;
    stop(): Promise<void>;
}
