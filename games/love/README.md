# Kanti Tiny for LÖVE

Use LÖVE with Lua 5.1 or LuaJIT on Apple silicon. Keep kanti_native.so beside the unpacked game. Copy voice.lua, kanti.lua and example/main.lua to the game root. Launch with the game directory as the working directory.

```lua
local voice = require("voice")
local mouth = 0
voice.speak("Welcome home.", function(v) mouth=v end)
-- In love.update with dt in seconds
voice.update(dt)
```

Call voice.say(text, done, seed) for a WAV or voice.stream(text, onSamples, seed, done) for little-endian PCM16 blocks. Callbacks run from update. The sample rate is 24000 and seed defaults to 0x5EED1234. Blank input raises a Lua argument error.

Build desktop modules from the `games` folder with `sh native/objects.sh && LUA51=/path/to/lua-5.1.5/src bash native/lua-build.sh`.
