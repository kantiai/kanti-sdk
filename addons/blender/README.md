# Kanti Tiny for Blender

This Blender extension turns Text Strips in the Video Sequence Editor into 24 kHz voice strips. It can also bake lip movement keyframes from the loudness of the speech.

## Install

Build the extension:

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/addons
make -C core/native lib
./blender/build.sh
```

In Blender, open **Edit > Preferences > Get Extensions > Install from Disk** and select `blender/dist/kanti_tts-1.0.0.zip`. The commands build the voice library for your own computer. To make one package for macOS, Linux and Windows, install Zig 0.14.1 and run `./core/native/build-cross.sh` before the build script.

## Example

```python
import bpy
bpy.ops.sequencer.effect_strip_add(type="TEXT", frame_start=1, frame_end=60, channel=1)
bpy.context.scene.sequence_editor.strips[0].text = "Action! Camera rolling."
bpy.ops.kanti.text_strips_to_voice()
```

## Build from source

```sh
./core/native/build-cross.sh && ./blender/build.sh && blender --background --python blender/test/proof_blender.py
```

## Licence

Apache-2.0 (Blender extension manifest also declares GPL-3.0-or-later compatibility). Includes `NOTICE` and `CMUDICT-LICENSE`.
