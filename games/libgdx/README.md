# Kanti Tiny for libGDX desktop

Add kanti-tts.jar to your desktop classpath. The JAR includes Windows and Linux x64 plus universal macOS libraries. Create an audio device in create(). Use a volatile float for mouth and read it during render.

```java
AudioDevice audio = Gdx.audio.newAudioDevice(24000,true);
KantiGdx npc = new KantiGdx(audio::writeSamples, v -> mouth=v);
npc.speak("Welcome home.");
// After playback, in dispose()
audio.dispose();
```

Voice.say(text) returns a future of mono short samples. Voice.stream(text, callback) calls the worker for each block. The last seed argument defaults to 0x5EED1234. Empty text throws IllegalArgumentException.

Build with JDK 17 and `FABRIC_LOADER=/path/to/fabric-loader.jar bash native/java/build.sh` on macOS from the `games` folder.
