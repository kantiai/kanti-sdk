# Kanti Tiny for Unity 6

Choose one of three ways to install it. Import kanti-tts.unitypackage. In the Package Manager, choose Install package from git URL and enter `https://github.com/kantiai/kanti-sdk.git?path=/games/unity/Assets/KantiTiny`. From a clone, choose Install package from disk and select Assets/KantiTiny/package.json. Open Demo/KantiTinyDemo and press Play. For your own NPC, add Kanti Say to it and Kanti Mouth to its mouth Transform.

```csharp
async void Start() {
    await GetComponent<KantiTiny.KantiSay>().Speak("Welcome back, captain.");
}
```

Say returns a Task of signed 16-bit mono samples at 24000 Hz. Stream takes an Action of short arrays. On native platforms that callback runs on a worker. Change Unity objects only on the main thread. Pass an optional uint seed last (default 0x5EED1234). Empty text raises ArgumentException. Speak replaces the previous line on the same component.

Windows and Linux use x64. macOS uses a universal bundle. Android uses ARM64 or ARMv7. iOS builds the C source as part of the player with fast math off. WebGL needs workers, WebAssembly and DecompressionStream. Start audio from a click on the web.

From the `games` folder run `bash unity/build.sh` with Clang, LLVM, LLD and Python 3. Run `bash unity/test/run.sh` to create the scene and export the package.

The Unity Asset Store version is made by `python3 store/build.py OUT`. `store/offline/run.sh` checks the C# without an editor.
