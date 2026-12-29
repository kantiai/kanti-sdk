# Kanti Tiny for MicroPython

Run `engine/package.sh micropython`. Build the module into the firmware.
Set KANTI to the absolute path of dist/micropython.
From the MicroPython source tree run
`make -C ports/rp2 BOARD=RPI_PICO2 USER_C_MODULES="$KANTI/micropython.cmake" -j1`.

```python
import kanti
with open("hello.pcm", "wb") as f:
    n = kanti.stream("Hello.", f.write)
print(n, kanti.sample_rate)
pcm = kanti.say("Hi.", 42)
```

Use a worker for interactive programs. The stream callback receives bytes.
say returns all the bytes together. Both accept an optional final seed, default 0x5EED1234.
Empty input raises ValueError and overlapping calls raise RuntimeError.
Allow 48 KB of storage for every second of signed 16-bit mono audio.

| Example | Board | Connect to |
|---|---|---|
| main.py | Pico 2 USB | Computer USB for the REPL and file transfer |

For the Unix port run `make -C ports/unix -j1 PROG=kanti-python USER_C_MODULES="$KANTI"`.
Use a distinct executable name because the build stores module objects under micropython.
