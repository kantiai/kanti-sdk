export interface NativeKantiTtsSpec {
  readonly sampleRate: number;
  readonly defaultSeed: number;
  warmUp(): Promise<void>;
  sayBase64(text: string, seed: number, speed: number): Promise<string>;
  streamChunks?(text: string, seed: number, onChunk: (pcmBase64: string) => void, speed: number): Promise<number>;
  streamBase64?(text: string, seed: number, speed: number): Promise<number>;
  subscribeChunk?(listener: (pcmBase64: string) => void): { remove(): void };
  speak(text: string, seed: number, speed: number): Promise<void>;
  stop(): Promise<void>;
}

let resolvedModule: NativeKantiTtsSpec | null = null;

export function setNativeKantiTtsForTesting(mod: NativeKantiTtsSpec | null): void {
  resolvedModule = mod;
}

function wrapExpoModule(mod: any): NativeKantiTtsSpec {
  return {
    sampleRate: typeof mod.sampleRate === "number" ? mod.sampleRate : 24000,
    defaultSeed: typeof mod.defaultSeed === "number" ? mod.defaultSeed : 0x5eed1234,
    warmUp: () => mod.warmUp(),
    sayBase64: (text, seed, speed) => mod.sayBase64(text, seed, speed),
    streamBase64: typeof mod.streamBase64 === "function" ? (text, seed, speed) => mod.streamBase64(text, seed, speed) : undefined,
    subscribeChunk:
      typeof mod.addListener === "function"
        ? (listener) => {
            const sub = mod.addListener("onKantiChunk", (ev: { pcmBase64?: string }) => {
              if (ev && typeof ev.pcmBase64 === "string" && ev.pcmBase64.length > 0) {
                listener(ev.pcmBase64);
              }
            });
            return {
              remove: () => {
                if (sub && typeof sub.remove === "function") {
                  sub.remove();
                }
              },
            };
          }
        : undefined,
    speak: (text, seed, speed) => mod.speak(text, seed, speed),
    stop: () => mod.stop(),
  };
}

function wrapReactNativeModule(rn: any, mod: any): NativeKantiTtsSpec {
  const constants = typeof mod.getConstants === "function" ? mod.getConstants() : mod;
  const NativeEventEmitterCtor = rn?.NativeEventEmitter;
  const emitter = typeof NativeEventEmitterCtor === "function" ? new NativeEventEmitterCtor(mod) : null;

  return {
    sampleRate: typeof constants?.sampleRate === "number" ? constants.sampleRate : 24000,
    defaultSeed: typeof constants?.defaultSeed === "number" ? constants.defaultSeed : 0x5eed1234,
    warmUp: () => mod.warmUp(),
    sayBase64: (text, seed, speed) => mod.sayBase64(text, seed, speed),
    streamBase64: typeof mod.streamBase64 === "function" ? (text, seed, speed) => mod.streamBase64(text, seed, speed) : undefined,
    subscribeChunk: emitter
      ? (listener) => {
          const sub = emitter.addListener("onKantiChunk", (ev: { pcmBase64?: string }) => {
            if (ev && typeof ev.pcmBase64 === "string" && ev.pcmBase64.length > 0) {
              listener(ev.pcmBase64);
            }
          });
          return {
            remove: () => {
              if (sub && typeof sub.remove === "function") {
                sub.remove();
              }
            },
          };
        }
      : undefined,
    speak: (text, seed, speed) => mod.speak(text, seed, speed),
    stop: () => mod.stop(),
  };
}

export async function getNativeKantiTts(): Promise<NativeKantiTtsSpec> {
  if (resolvedModule) {
    return resolvedModule;
  }

  // 1. Try Expo Modules API first (Expo managed / dev client / bare workflow with expo-modules-core).
  try {
    const expoCore: any = await import("expo-modules-core");
    if (expoCore && typeof expoCore.requireOptionalNativeModule === "function") {
      const mod = expoCore.requireOptionalNativeModule("KantiTts");
      if (mod) {
        resolvedModule = wrapExpoModule(mod);
        return resolvedModule;
      }
    }
  } catch {
    // Not running inside Expo; fall through to React Native TurboModule / NativeModules.
  }

  // 2. React Native New Architecture TurboModuleRegistry or Old Architecture NativeModules.
  // require and not import(): Metro's import() reads every export of react-native, and on iPhone the old
  // PushNotificationIOS export throws when its native part is not in the app.
  let cause: unknown;
  try {
    const rn: any = require("react-native");
    const mod =
      (rn?.TurboModuleRegistry?.get ? rn.TurboModuleRegistry.get("KantiTts") : null) ??
      rn?.NativeModules?.KantiTts ??
      null;
    if (mod) {
      resolvedModule = wrapReactNativeModule(rn, mod);
      return resolvedModule;
    }
  } catch (error) {
    cause = error;
  }

  throw new Error(
    "KantiTts native module is not linked." + (cause ? ` ${cause instanceof Error ? cause.message : String(cause)}` : "")
  );
}
