# Kanti Tiny for Phaser

Load KantiTiny.js as a classic script before your Phaser 3 game. Use this in create.

```
const voice=Kanti.forScene(this)
this.events.on("loudness", v=>mouth.scaleY=1+v*6)
this.input.on("pointerdown",()=>{
  voice.speak("Welcome back.")
})
```

The browser entry includes the kanti-tts worker. Start sound from a user gesture. Kanti.say(text) returns a promise for 24000 Hz mono Int16Array samples. Kanti.stream(text, callback) sends blocks. Kanti.attach(loudness).speak(text) plays a line. Add a uint32 seed last to override 0x5EED1234. Blank text rejects with KantiError code TEXT.

Rebuild from the `games` folder with `python3 web/build.py`.
