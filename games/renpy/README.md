# Voice your whole visual novel with one line

```renpy
define config.all_character_callbacks = [ kanti.talks ]
```

Now every character in your Ren'Py 8 game speaks every line. The voice is made on the player's computer, offline: nothing to record, no API key, no cost per line.

![A captain in Ren'Py says: The ferry leaves at six. Next to him the line of code that gives every character a voice](preview.png)

**[Hear it now](https://kantiai.com/?utm_source=renpy&utm_medium=listing)**: type a sentence and listen in your browser.

## Start

1. [Download this repository](https://github.com/kantiai/kanti-tts-renpy/archive/refs/heads/main.zip) and unpack it.
2. Copy the folder `kanti` into the folder `game` of your project.
3. Add the line above to your `script.rpy` and launch the project.

Use it as a finished voice, or while you write: hear every scene before you hire actors.

## Choose who speaks

Only one character:

```renpy
define e = Character("Eileen", callback=kanti.talks)
```

Give another character another reading of the lines, with any number from 1 up:

```renpy
define m = Character("Mira", callback=kanti.talks, cb_reading=7)
```

## Move the mouth

`kanti.Mouth` shows one of your pictures, from shut to wide open, by how loud the voice is right now:

```renpy
define e = Character("Eileen", callback=kanti.talks, cb_who="eileen")
image eileen mouth = kanti.Mouth("shut.png", "half.png", "open.png", who="eileen")
```

With `who`, the mouth moves only while that character speaks.

## The rest of it

| You want to | Do this |
|---|---|
| Speak without a dialogue window | `$ kanti.speak("The ferry leaves at six.")` |
| Stop | `$ kanti.stop()` |
| Know if a line is playing | `kanti.speaking()` |
| Use the level yourself | `kanti.loudness()`, from 0 to 1 |

The player's Voice volume and mute count. Text tags such as `{b}` are left out, and skipping is silent. Auto mode waits for the voice when the player has Wait for Voice switched on.

Ren'Py 8 on Windows, macOS and Linux (64-bit Intel or AMD). On phones and on the web the game runs and stays silent. One voice, English only.

## Test

`RENPY_SDK=/path/to/renpy-sdk sh test/run.sh` runs the real Ren'Py without a window. It speaks 50 sentences and compares every sample, then plays the example to its end in auto mode, and tries tags, `extend`, stop and a line of dots.

## More

[Other engines](https://github.com/kantiai/kanti-sdk/tree/main/games) · [A voice of your own](https://kantiai.com/for-products/?utm_source=renpy&utm_medium=listing)

Free for commercial games. Apache-2.0 for the code and the voice. Keep LICENSE, NOTICE and CMUDICT-LICENSE with your game: they are in the `kanti` folder already.
