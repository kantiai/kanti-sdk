declare module "react-native" {
  export interface TurboModule {
    getConstants?(): Record<string, unknown>;
  }
  export const TurboModuleRegistry: {
    get<T extends TurboModule>(name: string): T | null;
    getEnforcing<T extends TurboModule>(name: string): T;
  };
  export const NativeModules: Record<string, unknown>;
  export class NativeEventEmitter {
    constructor(nativeModule?: unknown);
    addListener(eventType: string, listener: (...args: any[]) => any): { remove(): void };
  }
}

declare module "expo-modules-core" {
  export function requireOptionalNativeModule<T = any>(moduleName: string): T | null;
}

declare function require(name: string): any;
