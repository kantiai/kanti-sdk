# Kanti Tiny for Elgato Stream Deck

This Stream Deck SDK v2 plugin speaks a phrase when you press a key. The voice runs on your computer in WebAssembly.

## Install

Build the plugin with Node:

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/addons
node stream-deck/build.js
```

Then open `stream-deck/dist/com.kantiai.kanti-tts.streamDeckPlugin`, and the Stream Deck app installs it.

## Example

Drag **Speak Phrase** onto any Stream Deck key, enter `"Be right back in five minutes."`, and press the key to speak offline.

## Build from source

```sh
./core/wasm/build.sh && node stream-deck/build.js && node stream-deck/test/proof.js
```

## Licence

Apache-2.0. Includes `NOTICE` and `CMUDICT-LICENSE`.
