# Kanti Tiny for TouchDesigner

This Python Script CHOP component makes 24 kHz mono voice channels on a background thread, so TouchDesigner's frame cook does not wait for the speech.

## Install

Build `libkanti`:

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/addons
make -C core/native lib
```

Place `touchdesigner/kanti_td.py` and the library from `core/native/build/` next to your `.toe` project.

## Example

```python
from kanti_td import KantiTouchDesigner
td_kanti = KantiTouchDesigner()
samples = td_kanti.say_floats("Projection cue one.")
# Inside Script CHOP onCook(scriptOp): td_kanti.fill_script_chop(scriptOp, samples)
```

## Build from source

```sh
make -C core/native lib && python3 touchdesigner/test/proof.py
```

## Licence

Apache-2.0. Includes `NOTICE` and `CMUDICT-LICENSE`.
