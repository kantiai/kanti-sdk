# Your GDevelop characters can talk

Add one extension and use the action **Speak**. The voice is made on the player's device, offline: no recordings, no API key, no server.

![A talking captain in GDevelop, and the two events that make him talk](preview.png)

**[Open the talking captain in GDevelop](https://editor.gdevelop.io/?project=https://raw.githubusercontent.com/kantiai/kanti-tts-gdevelop/main/example/captain.json)** and press Preview. Or [hear the voice in your browser](https://kantiai.com/?utm_source=gdevelop&utm_medium=listing) first.

## Start

1. Download [KantiTiny.json](https://raw.githubusercontent.com/kantiai/kanti-tts-gdevelop/main/KantiTiny.json).
2. In GDevelop 5, open the Project Manager, choose **Create or search for new extensions**, then **Import extension**, and pick the file.
3. Add an event: when the left mouse button is released, **Speak** `"The ferry leaves at six."`
4. For a mouth, add an event without a condition: set the height of the mouth sprite to `6 + 60 * KantiTiny::Loudness()`.

## What you get

| Name | What it does |
|---|---|
| Action **Speak** | Says a line of English text. A new line replaces the old one. The optional Reading, 1 or more, says it a little differently |
| Action **Stop speaking** | Stops the line at once |
| Action **Volume** | From 0 to 100, also while the voice speaks |
| Condition **Is speaking** | True until the line has ended. Invert it to go on with a dialogue |
| Expression `KantiTiny::Loudness()` | How loud the voice is right now, from 0 to 1 |
| Expression `KantiTiny::LastError()` | Why the last line was not spoken, or empty |

In a browser, start the first line from a click, a touch or a key. Browsers block sound before that.

One voice, English only.

## Test

`example/captain.json` ran in the GDevelop web editor with its Preview. `test/run.sh` speaks 50 sentences with the extension's own code and compares every sample.

## More

[Other engines](https://github.com/kantiai/kanti-sdk/tree/main/games) · [A voice of your own](https://kantiai.com/for-products/?utm_source=gdevelop&utm_medium=listing)

Apache-2.0 for the code and the voice. Keep LICENSE, NOTICE and CMUDICT-LICENSE with your copy.
