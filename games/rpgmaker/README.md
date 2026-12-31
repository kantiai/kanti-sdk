# Every message in your RPG Maker MZ game, spoken

Turn on one plugin and every **Show Text** message has a voice. It is made on the player's device, offline: nothing to record, no API key, no cost per line.

![A captain in an RPG Maker game. The message window says: Welcome aboard, Harold. The ferry leaves at six.](preview.png)

**[Hear it now](https://kantiai.com/?utm_source=rpgmaker&utm_medium=listing)**: type a sentence and listen in your browser.

## Start

1. Download [KantiTiny.js](https://raw.githubusercontent.com/kantiai/kanti-tts-rpgmaker/main/KantiTiny.js) (right click, Save as) and put it into the folder `js/plugins` of your project.
2. In RPG Maker MZ, open **Tools, Plugin Manager**, double-click an empty row, choose **KantiTiny** and set Status to **ON**.
3. Start a playtest and talk to somebody.

## Settings

| Setting | What it does |
|---|---|
| Speak every message | On: all Show Text messages are spoken. Off: only the Speak command |
| Only these speakers | Names as in the Name box. Empty: everybody speaks |
| Volume | From 0 to 100. The player's own SE Volume counts too |
| Mouth variable | A game variable that follows the voice from 0 (shut) to 100 (wide open). Use it to switch face pictures |

Two plugin commands: **Speak** says a line without a message window, **Stop speaking** stops it.

Codes for colours, icons and waits are left out. Names, variables and numbers are spoken: `\N[1]` becomes Harold. A message of only dots stays silent. When the player closes the message, the voice stops.

In a browser the sound starts after the first click, touch or key. One voice, English only.

## Test

`test/engine.py` runs the plugin in RPG Maker's own [open source game core](https://github.com/rpgtkoolmv/corescript) in Chromium and checks which words reach the voice. `test/run.sh` speaks 50 sentences and compares every sample.

## More

[Other engines](https://github.com/kantiai/kanti-sdk/tree/main/games) · [A voice of your own](https://kantiai.com/for-products/?utm_source=rpgmaker&utm_medium=listing)

Free for commercial games. Apache-2.0 for the code and the voice. Keep LICENSE, NOTICE and CMUDICT-LICENSE with your game.
