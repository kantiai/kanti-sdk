# Kanti Tiny in a window, for Windows

Type a text, press play and save it as a WAV. The voice runs on your PC.

![The Kanti Tiny window while it speaks](desktop-windows.png)

## Start it

You need Python 3.10 or later from [python.org](https://www.python.org/downloads/windows/), which includes Tkinter.

```sh
py -m pip install kanti-tts
pyw python/example/desktop_windows.pyw
```

If the window does not open, use `py` in place of `pyw` to see the error.

| Key | What it does |
|---|---|
| Ctrl+Enter | Play or stop |
| Esc | Stop |
| Ctrl+S | Save the WAV |

The first version was contributed in [#1](https://github.com/kantiai/kanti-sdk/pull/1).
