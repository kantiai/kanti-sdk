## Kanti voice

A button that speaks. The sound comes out of the computer that runs Companion.

1. Add this connection. There is nothing to set up.
2. Give a button the action **Say** and type the line. Variables work: `Guest $(internal:custom_guest) is on in two minutes.`
3. Press the button.

**Say** starts at once and stops the line before it, unless you choose "Wait for the line before". **Stop speaking** is silence.

The feedback **Speaking** colours a button while the voice speaks. The variables are `speaking` (true or false) and `last_line`.

On Linux and Raspberry Pi the sound goes through `paplay`, `pw-play` or `aplay`. Choose another player in the connection's settings if you need one.

Hear the voice first: [kantiai.com](https://kantiai.com/?utm_source=companion&utm_medium=listing)
