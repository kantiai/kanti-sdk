# Kanti Tiny for Jupyter

A small English voice for your notebook that speaks offline and tells you when a long cell is done.

**[Hear it](https://kantiai.com/?utm_source=pypi-jupyter&utm_medium=listing)**: type a sentence and listen in your browser.

The voice and its engine take 254 KB and run on the computer that runs your kernel. There is no server and no API key. Sound plays in the notebook page, so it also works with a remote kernel.

## Quick start

```sh
pip install kanti-tts-jupyter
```

```python
%load_ext kanti_jupyter
%say Hello from my notebook.
%kanti_notify 10
```

The last line speaks after every cell that takes 10 seconds or more, and says when a cell failed.

## Magics

| Magic | What it does |
|---|---|
| `%say TEXT` | Speaks one line |
| `%%say` | Speaks the whole cell |
| `%%say --save intro.wav` | Also saves a 24 kHz WAV file |
| `%%say --no-autoplay` | Shows the player and waits for a click |
| `%kanti_notify 10` | Tells you when a cell of 10 seconds or more ends |
| `%kanti_notify once Training complete.` | Says your words when the next cell ends |
| `%kanti_notify off` | Turns the messages off |

## Good to know

- Works with JupyterLab, Jupyter Notebook and IPython kernels on Python 3.9 or later.
- Includes libraries for macOS (Apple silicon and Intel), Linux x64 and arm64 (glibc 2.28 or later), and Windows x64.
- English only.
- A browser can block sound until you click the page once.
- For text to speech (TTS) in plain Python, use [`kanti-tts`](https://pypi.org/project/kanti-tts/).

## A voice of your own

Want your own voice in this size? See [kantiai.com/for-products](https://kantiai.com/for-products/).

## Source and licence

Source: [kanti-sdk/addons/jupyter](https://github.com/kantiai/kanti-sdk/tree/main/addons/jupyter). Code and voice are Apache-2.0. `NOTICE` and `CMUDICT-LICENSE` are in the package.
