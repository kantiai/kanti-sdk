# Kanti Tiny for Defold

Extract kanti-tts.zip and copy its kanti folder beside your game.project. You can also add `https://github.com/kantiai/kanti-sdk/raw/main/games/defold/kanti-tts.zip` to Dependencies and choose Project > Fetch Libraries. Build with native extensions for a desktop target. Put a Sound component named voice with a dedicated WAV on the guide. Add a game object named mouth. Attach example/guide.script to the guide.

```lua
local voice = require("kanti.voice")
local mouth = 0
voice.speak("Welcome home.", function(v) mouth=v end)
-- In update with dt in seconds
voice.update(dt)
```

Call voice.say(text, done, seed) for a WAV or voice.stream(text, onSamples, seed, done) for little-endian PCM16 blocks. Update delivers callbacks on the game thread. The sample rate is 24000 and seed defaults to 0x5EED1234. Blank input raises a Lua argument error.

Build the extension archive from the `games` folder with `python3 defold/package.py`.
