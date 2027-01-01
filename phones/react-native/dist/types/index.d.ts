import { setNativeKantiTtsForTesting } from "./nativeRuntime";
import type { NativeKantiTtsSpec } from "./nativeRuntime";
export type KantiErrorCode = "EMPTY_TEXT" | "SYNTHESIS_FAILED" | "AUDIO_ERROR" | "NATIVE_UNAVAILABLE";
export declare class KantiError extends Error {
    readonly code: KantiErrorCode;
    constructor(code: KantiErrorCode, message: string);
}
/** The last argument is a seed or these options. */
export interface KantiSpeechOptions {
    /** Unsigned 32-bit integer. The same seed gives the same samples. */
    seed?: number;
    /** From 0.5 (half as fast) to 2 (twice as fast). The normal speed is 1. Values beyond that range are held at its ends. */
    speed?: number;
}
export declare const sampleRate = 24000;
export declare const defaultSeed = 1592594996;
export { setNativeKantiTtsForTesting };
export type { NativeKantiTtsSpec };
export declare function encodeWav(pcm: Int16Array, rate?: number): Uint8Array;
export declare function warmUp(): Promise<void>;
export declare function say(text: string, options?: number | KantiSpeechOptions): Promise<Int16Array>;
export declare function sayWav(text: string, options?: number | KantiSpeechOptions): Promise<Uint8Array>;
export declare function stream(text: string, onSamples: (chunk: Int16Array) => void, options?: number | KantiSpeechOptions): Promise<number>;
export declare function speak(text: string, options?: number | KantiSpeechOptions): Promise<void>;
export declare function stop(): Promise<void>;
