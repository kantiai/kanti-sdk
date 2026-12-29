# Kanti Tiny for Raycast

This Raycast extension speaks the selected text or the clipboard on macOS. The voice runs on your Mac in WebAssembly and needs no API key.

## Install

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/addons
cd raycast
npm install
npx ray develop
```

Raycast then lists the extension under **Development**, and it stays there after you stop the command.

## Example

```js
const { KantiRaycastEngine } = require("./src/kanti");
const kanti = new KantiRaycastEngine();
await kanti.speak("Clipboard read aloud offline.");
```

## Build from source

```sh
./core/wasm/build.sh && node raycast/build.js && node raycast/test/proof.js
```

## Licence

Apache-2.0. Includes `NOTICE` and `CMUDICT-LICENSE`.
