# Kanti Tiny for Unreal Engine 5

Place Kanti in YourGame/Plugins. Regenerate project files and build the editor target. Add a Kanti Component to an Actor with a scene root. Connect BeginPlay to Speak. Bind Loudness to a mouth morph target.

```cpp
auto* Voice = GetOwner()->FindComponentByClass<UKantiComponent>();
if (Voice) {
    Voice->Loudness.AddDynamic(this, &UMyNPC::MoveMouth);
    Voice->Speak(TEXT("The ferry leaves at six."));
}
```

Use a UFUNCTION taking one float for MoveMouth. Say delivers little-endian signed PCM16 to On Say. Stream sends blocks to On Samples. Both use 24000 Hz mono. Seed defaults to 0x5EED1234. Failed reports EmptyText or NoSpeech. Audio work runs on a thread pool and delegates run on the game thread.

Build the native archives with `bash unreal/build.sh` from the `games` folder on macOS with LLVM. Build the plug-in with RunUAT BuildPlugin.

In the standalone ZIP, the unchanged C files are in Source/ThirdParty/KantiSource. Run `bash native.sh` from that folder to rebuild the three desktop libraries. Use Apple Clang and Homebrew LLVM on a Mac.
