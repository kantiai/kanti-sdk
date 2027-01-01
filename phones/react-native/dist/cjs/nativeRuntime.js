"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
Object.defineProperty(exports, "__esModule", { value: true });
exports.setNativeKantiTtsForTesting = setNativeKantiTtsForTesting;
exports.getNativeKantiTts = getNativeKantiTts;
let resolvedModule = null;
function setNativeKantiTtsForTesting(mod) {
    resolvedModule = mod;
}
function wrapExpoModule(mod) {
    return {
        sampleRate: typeof mod.sampleRate === "number" ? mod.sampleRate : 24000,
        defaultSeed: typeof mod.defaultSeed === "number" ? mod.defaultSeed : 0x5eed1234,
        warmUp: () => mod.warmUp(),
        sayBase64: (text, seed, speed) => mod.sayBase64(text, seed, speed),
        streamBase64: typeof mod.streamBase64 === "function" ? (text, seed, speed) => mod.streamBase64(text, seed, speed) : undefined,
        subscribeChunk: typeof mod.addListener === "function"
            ? (listener) => {
                const sub = mod.addListener("onKantiChunk", (ev) => {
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
function wrapReactNativeModule(rn, mod) {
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
                const sub = emitter.addListener("onKantiChunk", (ev) => {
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
async function getNativeKantiTts() {
    if (resolvedModule) {
        return resolvedModule;
    }
    // 1. Try Expo Modules API first (Expo managed / dev client / bare workflow with expo-modules-core).
    try {
        const expoCore = await Promise.resolve().then(() => __importStar(require("expo-modules-core")));
        if (expoCore && typeof expoCore.requireOptionalNativeModule === "function") {
            const mod = expoCore.requireOptionalNativeModule("KantiTts");
            if (mod) {
                resolvedModule = wrapExpoModule(mod);
                return resolvedModule;
            }
        }
    }
    catch {
        // Not running inside Expo; fall through to React Native TurboModule / NativeModules.
    }
    // 2. React Native New Architecture TurboModuleRegistry or Old Architecture NativeModules.
    // require and not import(): Metro's import() reads every export of react-native, and on iPhone the old
    // PushNotificationIOS export throws when its native part is not in the app.
    let cause;
    try {
        const rn = require("react-native");
        const mod = (rn?.TurboModuleRegistry?.get ? rn.TurboModuleRegistry.get("KantiTts") : null) ??
            rn?.NativeModules?.KantiTts ??
            null;
        if (mod) {
            resolvedModule = wrapReactNativeModule(rn, mod);
            return resolvedModule;
        }
    }
    catch (error) {
        cause = error;
    }
    throw new Error("KantiTts native module is not linked." + (cause ? ` ${cause instanceof Error ? cause.message : String(cause)}` : ""));
}
