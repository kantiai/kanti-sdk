# Kanti Tiny for pygame

Put kanti_pygame.py, native/kanti_voice.py and native/bin beside your script. Copy the notices too. Initialize the pygame mixer. Run example/guide.py or add this to your game.

```python
from kanti_pygame import KantiSay
voice = KantiSay(lambda v: setattr(mouth, "height", 5+int(50*v)))
voice.speak("Welcome home.")
# In the frame loop
voice.update()
```

say(text) returns a Future of mono PCM16 bytes. stream(text, callback) calls the worker callback on blocks. sample_rate is 24000. The optional seed defaults to 0x5EED1234. Blank lines raise TextError.

Rebuild desktop libraries from the `games` folder with `bash native/build.sh`.
