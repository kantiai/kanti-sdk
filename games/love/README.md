# Your LÖVE characters can talk

Copy one folder, call `captain:speak("The ferry leaves at six.")`, and he says it. The voice is made on the player's computer, offline: 254 KB, no API key.

![A captain drawn in LÖVE with the line: Welcome aboard. The ferry leaves at six. Next to him the code that makes him say it](preview.png)

**[Hear it now](https://kantiai.com/?utm_source=love&utm_medium=listing)**: type a sentence and listen in your browser.

## Start

Copy the `kanti` folder into your game.

```lua
local kanti = require("kanti")
local captain = kanti.newVoice()

function love.load()
    captain:speak("The ferry leaves at six.")
end

function love.update()
    kanti.update()
end

function love.draw()
    love.graphics.circle("fill", 400, 280, 120)
    love.graphics.setColor(0, 0, 0)
    love.graphics.rectangle("fill", 360, 310, 80, 5 + 50 * captain.loudness)
    love.graphics.setColor(1, 1, 1)
end
```

It works from a folder and from a `.love` file. The character in the picture is `example/main.lua`.

## The rest of it

| You want to | Do this |
|---|---|
| Move the mouth | `captain.loudness` runs from 0 to 1 while a line plays |
| Stop | `captain:stop()` |
| Wait for the end | `captain:isSpeaking()` |
| Make a mouse or a giant | `captain.pitch = 1.4` or `0.8`, before `speak` |
| Set the volume | `captain.volume = 0.5`, before `speak` |
| Give a line another reading | `captain:speak("...", 7)` |
| Get the sound itself | `kanti.say(text, function(soundData, message) ... end)` |

The voice works on its own thread, so your frames keep running. Blank text raises an error.

LÖVE 11 on Windows (64-bit), macOS and Linux (64-bit Intel or AMD). One voice, English only. It does not run on phones or in love.js.

## Test

`LOVE=/path/to/love sh test/run.sh` runs the real LÖVE without a window. It speaks 50 sentences and compares every sample, plays one line to its end, cuts one short and tries blank text.

## More

[Plain Lua](https://github.com/kantiai/kanti-tts-lua) · [Other engines](https://github.com/kantiai/kanti-sdk/tree/main/games) · [A voice of your own](https://kantiai.com/for-products/?utm_source=love&utm_medium=listing)

Apache-2.0 for the code and the voice. Keep LICENSE, NOTICE and CMUDICT-LICENSE with your copy.
