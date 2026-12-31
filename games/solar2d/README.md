# Your Solar2D characters can talk

`voice.speak("The ferry leaves at six.")` and the voice comes out. It is made on the player's device, offline: 254 KB of voice and engine, no recordings, no API key.

![A character with the line: The ferry leaves at six. Next to him the Lua code that makes him say it](preview.png)

**[Hear it now](https://kantiai.com/?utm_source=solar2d&utm_medium=listing)**: type a sentence and listen in your browser.

For the Simulator on a Mac, Mac apps, iPhone and Android. No account and no store: Solar2D loads the plugin by itself.

## Start

1. Put [`kanti.lua`](kanti.lua) and [`voice.lua`](voice.lua) next to your `main.lua`.
2. Add this to `build.settings`:

```lua
local files = "https://raw.githubusercontent.com/kantiai/kanti-tts-solar2d/v1.0.1/plugin/"

settings = {
	plugins = {
		["plugin.kanti"] = {
			publisherId = "com.kantiai",
			supportedPlatforms = {
				["mac-sim"] = { url = files .. "mac-sim.tgz" },
				macos = { url = files .. "mac-sim.tgz" },
				iphone = { url = files .. "iphone.tgz" },
				["iphone-sim"] = { url = files .. "iphone-sim.tgz" },
				android = { url = files .. "android.tgz" },
			},
		},
	},
}
```

3. In `main.lua`:

```lua
local voice = require("voice")
local mouth = display.newRect(display.contentCenterX, display.contentCenterY, 80, 6)

local last = system.getTimer()
Runtime:addEventListener("enterFrame", function(event)
    voice.update((event.time - last) / 1000)
    last = event.time
end)

voice.speak("The ferry leaves at six.", function(level)
    mouth.height = 6 + 60 * level
end)
```

`example` is a small talking face, with its `build.settings`.

## What you can call

| Call | What it does |
|---|---|
| `voice.speak(text, onLoudness, seed)` | Plays a line. The callback gets the level of the voice, from 0 to 1. A seed gives another reading |
| `voice.say(text, done, seed)` | Gives you the line as a WAV string and plays nothing |
| `voice.stream(text, onSamples, seed, done)` | Blocks of 16-bit mono samples at 24000 Hz while the line is being made |
| `voice.update(seconds)` | Call it in every frame. All callbacks run from here |

The voice works on its own thread. Blank text raises an error. One voice, English only.

On Windows, bake your lines to WAV files with the free [Voice Line Baker](https://github.com/kantiai/kanti-tts-baker) and play them with `audio.loadSound`.

## Test

We ran Solar2D's own download script with these settings for all five platforms, with the files on a local server. The Mac plugin then spoke 50 sentences in Lua 5.1 on both kinds of Mac, and every sample was compared. The iPhone and Android files are built from the same source (iOS 12, Android 5 and later, 16 KB pages). Something odd on your phone? [Tell us](https://github.com/kantiai/kanti-tts-solar2d/issues).

## More

[Plain Lua](https://github.com/kantiai/kanti-tts-lua) · [Other engines](https://github.com/kantiai/kanti-sdk/tree/main/games) · [A voice of your own](https://kantiai.com/for-products/?utm_source=solar2d&utm_medium=listing)

Apache-2.0 for the code and the voice. Keep LICENSE, NOTICE and CMUDICT-LICENSE with your game.
