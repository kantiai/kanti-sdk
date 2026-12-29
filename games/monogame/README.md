# Kanti Tiny for MonoGame

Copy Voice.cs, KantiSpeaker.cs and example/Guide.cs into your desktop game. Put the platform library from native/bin next to the executable. The guide plays speech with SoundEffect.

```csharp
var guide = new Guide();
guide.Greet();
// In Update
guide.Update();
float mouth = guide.Mouth;
```

Dispose the guide when done. Voice.Say(text) returns a Task of PCM16 samples at 24000 Hz. Voice.Stream(text, callback) sends blocks on the worker. The optional seed defaults to 0x5EED1234. Empty input raises ArgumentException. Rebuild with `bash native/build.sh && sh monogame/build.sh` in the `games` folder.
