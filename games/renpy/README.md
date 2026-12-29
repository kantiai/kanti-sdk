# Kanti Tiny for Ren'Py 8

Put kanti_renpy.py, native/kanti_voice.py and native/bin in game/python-packages. Keep the libraries outside RPA archives. Copy example/guide.rpy into game and call kanti_demo. Its timer updates the mouth.

```renpy
label greeting:
    show screen talking_guide
    $ kanti_renpy.guide.speak("Welcome home.")
    "Guide" "Welcome home."
    return
```

say(text) returns a Future of mono PCM16 bytes. stream(text, callback) sends blocks on the worker. sample_rate is 24000. Seed defaults to 0x5EED1234. Blank lines raise TextError. Keep the imported module outside rollback state.

Rebuild desktop libraries from the `games` folder with `bash native/build.sh`.
