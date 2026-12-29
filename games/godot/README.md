# Kanti Tiny for Godot 4.4+

Copy addons/kanti into your project. Let Godot import it. Attach this to a Node2D with a Mouth child or run example/Npc.tscn.

```gdscript
func _ready():
    var voice = KantiSay.new()
    add_child(voice)
    voice.loudness.connect(func(v): $Mouth.scale.y = 1.0 + v * 4)
    voice.speak("The ferry leaves at six.")
```

Use `await voice.say(text, seed)` for signed little-endian 16-bit mono bytes at 24000 Hz. Use `await voice.stream_samples(text, callback, seed)` for blocks on the main thread. AudioStreamPlayer owns the name stream. Seed defaults to 0x5EED1234. Connect failed to handle ERR_INVALID_PARAMETER for blank text. Keep the node in the tree until playback ends. Synthesis uses the worker pool and one shared lock.

From the `games` folder run `sh godot/build.sh` on macOS. Use `bash native/cross.sh godot/addons/kanti/bin godot/src/extension.c` with LLVM and LLD for Windows and Linux x64.
