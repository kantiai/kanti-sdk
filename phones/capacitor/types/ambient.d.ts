declare module "@capacitor/core" {
  export function registerPlugin<T = any>(pluginName: string, implementations?: Record<string, unknown>): T;
}
