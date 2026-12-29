# Kanti Tiny for GDevelop

Import KantiTiny.json as an extension in GDevelop 5. Add a Mouth sprite.

```
Mouse released
Trigger once
Kanti Tiny > Speak "Welcome back."
Every frame > Mouth > Set Y scale
0.1 + SceneVariable(KantiLoudness)
```

The browser entry includes the kanti-tts worker. Start sound from a user gesture. Kanti.say(text) returns a promise for 24000 Hz mono Int16Array samples. Kanti.stream(text, callback) sends blocks. Kanti.attach(loudness).speak(text) plays a line. Add a uint32 seed last to override 0x5EED1234. Blank text rejects with KantiError code TEXT.

Rebuild from the `games` folder with `python3 web/build.py`.
