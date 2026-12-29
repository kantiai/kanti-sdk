# Kanti Tiny for DaVinci Resolve

This script reads the markers on your DaVinci Resolve timeline, makes a 24 kHz WAV voiceover clip for each one, and places the clips in the Media Pool and on the active timeline.

## Install

Build `libkanti`:

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/addons
make -C core/native lib
```

Copy `davinci-resolve/KantiTinyVoice.py` and the library from `core/native/build/` into DaVinci Resolve's scripts folder:

- macOS: `~/Library/Application Support/Blackmagic Design/DaVinci Resolve/Fusion/Scripts/Utility/`
- Windows: `%APPDATA%\Blackmagic Design\DaVinci Resolve\Support\Fusion\Scripts\Utility\`
- Linux: `~/.local/share/DaVinciResolve/Fusion/Scripts/Utility/`

## Example

```python
from KantiTinyVoice import KantiResolveEngine, generate_marker_voiceovers
engine = KantiResolveEngine()
engine.say_wav_file("Cut to the wide angle on frame 120.", "cue_120.wav")
```

## Build from source

```sh
make -C core/native lib && python3 davinci-resolve/test/proof.py
```

## Licence

Apache-2.0. Includes `NOTICE` and `CMUDICT-LICENSE`.
