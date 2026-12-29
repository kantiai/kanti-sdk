# Kanti Tiny for Sublime Text

This Sublime Text 4 plugin reads selections and build errors aloud and tells you when a long build is done. It works offline and needs no API key.

## Install

Build the voice library:

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/addons
make -C core/native lib
```

In Sublime Text, choose **Preferences > Browse Packages...**. Copy the `sublime` folder there as `KantiTTS`, and put the library from `core/native/build/` inside it.

## Example

```python
from kanti_engine import KantiEngine
engine = KantiEngine()
wav = engine.say_wav("Build finished with zero errors.")
open("build-done.wav", "wb").write(wav)
```

## Build from source

```sh
make -C core/native lib && python3 sublime/test/proof.py
```

## Licence

Apache-2.0. Includes `NOTICE` and `CMUDICT-LICENSE`.
