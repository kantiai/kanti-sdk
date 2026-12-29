# Kanti Tiny for Garry's Mod

Copy addon to garrysmod/addons/kanti. Add example/guide.lua to its lua/autorun/client folder. Run kanti_guide in the local console. The mouth follows the audio channel.

```lua
local mouth = 0
local function loudness(level)
    mouth=level
end
KantiPlayLine(1,loudness)
```

Build from your dialogue with `baker/kanti-lines script.csv out && python3 gmod/build.py out`. This uses FFmpeg for 44100 Hz WAV export.
