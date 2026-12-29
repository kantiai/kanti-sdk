# Kanti Tiny for RPG Maker MZ

Copy KantiTiny.js to js/plugins. Enable KantiTiny in RPG Maker MZ. In an event choose Plugin Command, Speak. Select a mouth variable. For a Script event use

```
const mouth = v=>{
  $gameVariables.setValue(1,Math.round(100*v))
}
const voice=Kanti.attach(mouth)
voice.speak("Welcome back.")
```

The browser entry includes the kanti-tts worker. Start sound from a user gesture. Kanti.say(text) returns a promise for 24000 Hz mono Int16Array samples. Kanti.stream(text, callback) sends blocks. Kanti.attach(loudness).speak(text) plays a line. Add a uint32 seed last to override 0x5EED1234. Blank text rejects with KantiError code TEXT.

Rebuild from the `games` folder with `python3 web/build.py`.
