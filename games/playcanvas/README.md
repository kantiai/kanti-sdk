# Kanti Tiny for PlayCanvas

Add KantiTiny.js as a classic script asset. Attach kantiSay to the NPC. In a second script use the mouse event below.

```
const npc=this.entity
npc.on("loudness", v=>mouth.setLocalScale(1,0.1+v,1))
this.app.mouse.on("mousedown",()=>{
  npc.script.kantiSay.speak("Welcome back.")
})
```

The browser entry includes the kanti-tts worker. Start sound from a user gesture. Kanti.say(text) returns a promise for 24000 Hz mono Int16Array samples. Kanti.stream(text, callback) sends blocks. Kanti.attach(loudness).speak(text) plays a line. Add a uint32 seed last to override 0x5EED1234. Blank text rejects with KantiError code TEXT.

Rebuild from the `games` folder with `python3 web/build.py`.
