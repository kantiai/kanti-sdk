# Kanti Tiny for Python

Text to speech in 251 KB, voice included. [Hear it at kantiai.com](https://kantiai.com) · [Source](https://github.com/kantiai/kanti-sdk) · [Chip builds](https://github.com/kantiai/kanti-tts)

Install with `python -m pip install kanti-tts`. The wheel contains the English voice. It uses ctypes and works offline.

```python
from kanti_tts import say, stream, sample_rate, write_wav
samples = say("Hello, I am Kanti.")
print(len(samples) / sample_rate)
stream("Good morning.", lambda block: print(len(block)))
write_wav("voice.wav", "See you later.")
write_wav("slow.wav", "Please listen carefully.", speed=0.8)
```

Run `kanti-tts "Hello there." out.wav` or `python -m kanti_tts "Hello there." out.wav`. To play locally call `speak("Hello there.")`. Playback uses afplay on macOS, aplay on Linux and winsound on Windows.

- Audio is mono at 24000 Hz. Each block is an owned `array('h')`. Set `seed=` to an unsigned 32-bit integer. The default is `0x5EED1234`.
- Set `speed=` from 0.5, half as fast, to 2, twice as fast, in every function that takes a text, or use `--speed` on the command line. The pitch stays the same. At 1, the default, you get the normal reading. Values beyond that range are held at its ends.
- Install `python -m pip install "kanti-tts[numpy]"` for `say(text, numpy=True)` with dtype int16.
- Blank input raises `TextError`. A failed `write_wav` leaves the file that was there as it was. Calls are serialized. Finish the stream callback before starting another request.
- In an event loop use `await say_async(text)`, `await stream_async(text, callback)` or `await speak_async(text)`. The stream callback runs on a worker thread. Send UI changes to the main loop.

Build from source with `python -m pip wheel .` in the Python folder or extracted source archive. Use a C99 compiler on macOS or Linux, or Zig 0.14.1 on Windows. Keep LICENSE, NOTICE and CMUDICT-LICENSE with the voice.
