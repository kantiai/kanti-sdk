import { setNativeKantiTtsForTesting } from "./nativeRuntime";
import type { NativeKantiTtsSpec } from "./nativeRuntime";
export type KantiErrorCode = "EMPTY_TEXT" | "SYNTHESIS_FAILED" | "AUDIO_ERROR" | "NATIVE_UNAVAILABLE";
export declare class KantiError extends Error {
    readonly code: KantiErrorCode;
    constructor(code: KantiErrorCode, message: string);
}
export declare const sampleRate = 24000;
export declare const defaultSeed = 1592594996;
export { setNativeKantiTtsForTesting };
export type { NativeKantiTtsSpec };
export declare function encodeWav(pcm: Int16Array, rate?: number): Uint8Array;
export declare function warmUp(): Promise<void>;
export declare function say(text: string, seed?: number): Promise<Int16Array>;
export declare function sayWav(text: string, seed?: number): Promise<Uint8Array>;
export declare function stream(text: string, onSamples: (chunk: Int16Array) => void, seed?: number): Promise<number>;
export declare function speak(text: string, seed?: number): Promise<void>;
export declare function stop(): Promise<void>;
