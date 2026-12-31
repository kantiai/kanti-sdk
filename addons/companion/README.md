# A Companion button that speaks

![Companion with the Say action, and what the voice says](preview.png)

"You are on in two minutes." Type a line on a button, or use a variable, and the Companion computer says it into your room, your intercom or your stream.

**[Hear the voice first](https://kantiai.com/?utm_source=companion&utm_medium=listing)**: type any sentence and listen.

## Start

1. Download the `.tgz` file from the [latest release](https://github.com/kantiai/companion-module-kantiai-voice/releases/latest).
2. In Companion open **Modules**, choose **Import module package** and pick the file.
3. In **Connections** add **Kanti AI: Kanti Tiny voice**. There is nothing to set up.
4. Give a button the action **Say** and type the line.

Variables work, so one button can say a different name each time: `$(internal:custom_guest) is on in two minutes.`

| Part | What it does |
|---|---|
| Action **Say** | Speaks the line at once, or after the line before |
| Action **Stop speaking** | Silence |
| Feedback **Speaking** | Colours the button while the voice speaks |
| Variables | `speaking`, `last_line` |

The speech is made on the Companion computer. No internet, no account, no fee for each word. English. Companion 4.3 or newer.

## How it is tested

Every change is imported into the real Companion, a button is pressed, and the sound card is recorded: [test/in_companion.py](test/in_companion.py).

## Licence

The module is MIT. The voice file is Apache-2.0 (`LICENSE-VOICE`, `NOTICE`, `CMUDICT-LICENSE`). Made by [Kanti AI](https://kantiai.com/?utm_source=companion&utm_medium=listing).
