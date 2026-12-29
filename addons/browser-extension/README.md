# Kanti Tiny for Chrome, Edge, and Firefox

This extension reads selected web text aloud in Chrome, Edge and Firefox. It uses one Manifest V3 codebase, and the voice runs in a WebAssembly worker. It makes no network requests and asks for no host permissions.

## Install

Build it with Node:

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/addons
node browser-extension/build.js
```

- In Chrome or Edge, open the Extensions page, turn on developer mode, choose **Load unpacked** and select `browser-extension/build/chrome-edge`.
- In Firefox, open `about:debugging#/runtime/this-firefox`, choose **Load Temporary Add-on** and select `browser-extension/build/firefox/manifest.json`.

## Example

Select text on any page, right-click **Read with Kanti Tiny**, or press `Alt+Shift+K`. Or use the toolbar popup to type text and download a 24 kHz WAV file.

## Build from source

```sh
./core/wasm/build.sh && node browser-extension/build.js && node browser-extension/test/proof.js
```

## Licence

Apache-2.0. Includes `NOTICE` and `CMUDICT-LICENSE`.
