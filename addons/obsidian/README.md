# Kanti Tiny for Obsidian

This Obsidian plugin reads selected text or a whole note aloud and saves 24 kHz WAV files into your vault. It works on desktop and mobile (`isDesktopOnly: false`).

## Install

Build the plugin with Node and copy it into your vault:

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/addons
node obsidian/build.js
mkdir -p /path/to/vault/.obsidian/plugins/kanti-tts
cp obsidian/dist/* /path/to/vault/.obsidian/plugins/kanti-tts/
```

In Obsidian, open **Settings > Community plugins**, press the reload button and turn on **Kanti Tiny TTS**.

## Example

Open Command Palette (`Cmd+P` / `Ctrl+P`) and run:
- `Kanti Tiny TTS: Read selection aloud`
- `Kanti Tiny TTS: Read current note aloud`
- `Kanti Tiny TTS: Export selection or note to WAV in vault`

## Build from source

```sh
./core/wasm/build.sh && node obsidian/build.js && node obsidian/test/proof.js
```

## Licence

Apache-2.0. Includes `NOTICE` and `CMUDICT-LICENSE`.
