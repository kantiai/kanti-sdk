# Your Construct 3 characters can talk

Add one object, use the action **Speak**, and your character says it. The voice is made on the player's device, offline: no recordings, no API key, no server.

![A talking captain in Construct 3, and the two events that make him talk](preview.png)

**[Hear it now](https://kantiai.com/?utm_source=construct&utm_medium=listing)**: type a sentence and listen in your browser.

## Start

1. Download [kanti-tts.c3addon](https://raw.githubusercontent.com/kantiai/kanti-tts-construct/main/kanti-tts.c3addon).
2. In Construct 3, open **Menu, View, Addon manager**, choose **Install new addon**, pick the file and restart Construct.
3. Add the object **Kanti Tiny** and the object **Mouse** to your project.
4. Add an event: **Mouse, On click**, then **Kanti Tiny, Speak** `"The ferry leaves at six."`
5. For a mouth: **System, Every tick**, then set the height of the mouth sprite to `6 + 60 * KantiTiny.Loudness`.

Or open [captain.c3p](https://raw.githubusercontent.com/kantiai/kanti-tts-construct/main/example/captain.c3p), the game in the picture, after step 2. It fits in the free edition.

## What you get

| Name | What it does |
|---|---|
| Action **Speak** | Says a line of English text. A new line replaces the old one. Reading 0 is the usual one, each number from 1 up says it a little differently |
| Action **Stop** | Stops the line at once |
| Action **Set volume** | From 0 to 100, also while the voice speaks |
| Condition **On line end** | Triggered when a line has been spoken to its end |
| Condition **Is speaking** | True while a line is being prepared or played |
| Condition **On error** | Triggered when a line could not be spoken |
| Expression `KantiTiny.Loudness` | How loud the voice is right now, from 0 to 1 |
| Expression `KantiTiny.LastError` | Why the last line was not spoken, or empty |

In a browser, start the first line from a click, a touch or a key. Browsers block sound before that.

One voice, English only.

## Test

`test/editor.py` installs the addon in the real Construct 3 web editor, opens the example, previews it and watches the mouth. `test/run.sh` speaks 50 sentences with the addon's own code and compares every sample.

## More

[Other engines](https://github.com/kantiai/kanti-sdk/tree/main/games) · [A voice of your own](https://kantiai.com/for-products/?utm_source=construct&utm_medium=listing)

Apache-2.0 for the code and the voice. Keep LICENSE, NOTICE and CMUDICT-LICENSE with your copy.
