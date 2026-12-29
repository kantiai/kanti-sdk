# Kanti Tiny for Cocos Creator

Import KantiTiny.js as a plug-in script for the Cocos Creator 3 web target. Attach example/Guide.ts to a node with UITransform and a Mouth child.

```
const voice=(globalThis as any).Kanti.forNode(this.node)
this.node.on("loudness",(v:number)=>mouth.setScale(1,.1+v,1))
this.node.on(Node.EventType.TOUCH_END,()=>{
  voice.speak("Welcome back.")
})
```

The browser entry includes the kanti-tts worker. Start sound from a user gesture. Kanti.say(text) returns a promise for 24000 Hz mono Int16Array samples. Kanti.stream(text, callback) sends blocks. Kanti.attach(loudness).speak(text) plays a line. Add a uint32 seed last to override 0x5EED1234. Blank text rejects with KantiError code TEXT.

Rebuild from the `games` folder with `python3 web/build.py`.
