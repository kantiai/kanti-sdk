# Kanti Tiny for Construct 3

Install kanti-tts.c3addon in Addon Manager. Restart Construct 3. Insert Kanti Tiny. The addon selects the DOM runtime for playback. Voice synthesis runs on its own worker.

```
Add Mouse
Add Mouth sprite
On click > Kanti Tiny > Speak "Welcome back."
Every tick > Mouth > Set height
4 + 30 * KantiTiny.Loudness
```

The browser entry includes the kanti-tts worker. Start sound from a user gesture. Kanti.say(text) returns a promise for 24000 Hz mono Int16Array samples. Kanti.stream(text, callback) sends blocks. Kanti.attach(loudness).speak(text) plays a line. Add a uint32 seed last to override 0x5EED1234. Blank text rejects with KantiError code TEXT.

Rebuild from the `games` folder with `python3 web/build.py`.
