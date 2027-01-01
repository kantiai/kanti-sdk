import type { TurboModule } from "react-native";
import { TurboModuleRegistry } from "react-native";

export interface Spec extends TurboModule {
  getConstants(): {
    sampleRate: number;
    defaultSeed: number;
  };
  warmUp(): Promise<void>;
  sayBase64(text: string, seed: number, speed: number): Promise<string>;
  streamBase64(text: string, seed: number, speed: number): Promise<number>;
  speak(text: string, seed: number, speed: number): Promise<void>;
  stop(): Promise<void>;
  addListener(eventName: string): void;
  removeListeners(count: number): void;
}

export default TurboModuleRegistry.get<Spec>("KantiTts");
