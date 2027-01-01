export interface NativeKantiTtsSpec {
    readonly sampleRate: number;
    readonly defaultSeed: number;
    warmUp(): Promise<void>;
    sayBase64(text: string, seed: number, speed: number): Promise<string>;
    streamChunks?(text: string, seed: number, onChunk: (pcmBase64: string) => void, speed: number): Promise<number>;
    streamBase64?(text: string, seed: number, speed: number): Promise<number>;
    subscribeChunk?(listener: (pcmBase64: string) => void): {
        remove(): void;
    };
    speak(text: string, seed: number, speed: number): Promise<void>;
    stop(): Promise<void>;
}
export declare function setNativeKantiTtsForTesting(mod: NativeKantiTtsSpec | null): void;
export declare function getNativeKantiTts(): Promise<NativeKantiTtsSpec>;
