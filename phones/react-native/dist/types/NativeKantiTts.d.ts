import type { TurboModule } from "react-native";
export interface Spec extends TurboModule {
    getConstants(): {
        sampleRate: number;
        defaultSeed: number;
    };
    warmUp(): Promise<void>;
    sayBase64(text: string, seed: number): Promise<string>;
    streamBase64(text: string, seed: number): Promise<number>;
    speak(text: string, seed: number): Promise<void>;
    stop(): Promise<void>;
    addListener(eventName: string): void;
    removeListeners(count: number): void;
}
declare const _default: Spec | null;
export default _default;
