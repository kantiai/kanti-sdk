# Kanti Tiny for Solar2D

Use a desktop native Lua plug-in build for Apple silicon. Copy plugin/kanti.so into the Lua C module path under plugin, then copy kanti.lua, voice.lua and example/main.lua to the project. The plug-in writes a temporary WAV on its worker.

```lua
local voice = require("voice")
local mouth = 0
voice.speak("Welcome home.", function(v) mouth=v end)
-- In the enterFrame listener with dt in seconds
voice.update(dt)
```

Call voice.say(text, done, seed) for a WAV or voice.stream(text, onSamples, seed, done) for little-endian PCM16 blocks. Callbacks run from update. The sample rate is 24000 and seed defaults to 0x5EED1234. Blank input raises a Lua argument error.

Build desktop modules from the `games` folder with `sh native/objects.sh && LUA51=/path/to/lua-5.1.5/src bash native/lua-build.sh`.
