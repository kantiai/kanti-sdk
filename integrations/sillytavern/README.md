# Kanti for SillyTavern

**Your characters speak, and nothing leaves your browser.** The whole English voice is 254 KB and sits inside the extension. No server to run, no API key, no model to download.

[![Kanti speaks in SillyTavern](https://raw.githubusercontent.com/kantiai/SillyTavern-Kanti/main/assets/card.png)](https://kantiai.com/?utm_source=sillytavern&utm_medium=listing)

[Type your own line and hear it](https://kantiai.com/?utm_source=sillytavern&utm_medium=listing) · [All toolkits](https://github.com/kantiai/kanti-sdk)

## Install

1. Open **Extensions > Install extension** and paste:

   ```
   https://github.com/kantiai/SillyTavern-Kanti
   ```

2. Open **Extensions > TTS** and select **Kanti** as the provider.
3. Tick **Enabled**. New answers are read aloud from then on.

![The TTS panel with Kanti selected](https://raw.githubusercontent.com/kantiai/SillyTavern-Kanti/main/assets/screenshot.png)

## Voices

It is one voice at three pitches: **Kanti**, **Kanti, lower** and **Kanti, higher**. Give each character its own in the voice list of the TTS panel.

Long answers are cut at sentence ends, so the first words play while the rest is made.

## Good to know

- Needs SillyTavern 1.20.0 or newer. Tested with 1.20.2 in Chromium.
- English only.
- It contacts no other server. The sound is made in the browser tab, on your computer or phone.

## Build the voice from source

`kanti/voice.js` holds the voice as WebAssembly. Its C source is in `source/`. With clang, lld and Node.js:

```sh
sh source/npm/build.sh
cp source/npm/voice.js kanti/voice.js
```

Need a voice of your own? [Kanti AI makes them](https://kantiai.com/for-products/?utm_source=sillytavern&utm_medium=listing).

## Licence

Apache-2.0. Keep `kanti/LICENSE`, `kanti/NOTICE` and `kanti/CMUDICT-LICENSE` with the extension.
