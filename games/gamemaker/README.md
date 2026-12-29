# Kanti Tiny for GameMaker

Use the HTML5 target. Put KantiTiny.yy and KantiTiny.js in extensions/KantiTiny and add the existing extension. Call kt_speak on a mouse press and use kt_loudness in Step.

```
if (mouse_check_button_pressed(mb_left)) {
    kt_speak("Welcome back.");
}
obj_mouth.image_yscale = 0.1 + kt_loudness();
if (kt_last_error() != "") show_debug_message(kt_last_error());
```

The browser entry includes the kanti-tts worker. Start sound from a user gesture. Kanti.say(text) returns a promise for 24000 Hz mono Int16Array samples. Kanti.stream(text, callback) sends blocks. Kanti.attach(loudness).speak(text) plays a line. Add a uint32 seed last to override 0x5EED1234. Blank text rejects with KantiError code TEXT.

Rebuild from the `games` folder with `python3 web/build.py`.
