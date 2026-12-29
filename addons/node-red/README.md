# Kanti Tiny for Node-RED (`node-red-contrib-kanti-tts`)

This Node-RED node turns `msg.payload` text into a 24 kHz mono WAV `Buffer` or `Int16Array` PCM. The voice runs inside Node-RED in WebAssembly, so it needs no API key.

## Install

Pack the node from a clone and install it into your Node-RED folder:

```sh
git clone https://github.com/kantiai/kanti-sdk
npm pack ./kanti-sdk/addons/node-red --pack-destination ~/.node-red
cd ~/.node-red
npm install ./node-red-contrib-kanti-tts-1.0.0.tgz
```

Restart Node-RED, and **kanti-tts** appears in the palette.

## Example

Inject `"Front door sensor triggered."` into `kanti-tts` and route `msg.payload` to a File Out, Dashboard Audio, or MQTT node.

## Build from source

```sh
./core/wasm/build.sh && node node-red/build.js && node node-red/test/proof.js
```

## Licence

Apache-2.0. Includes `NOTICE` and `CMUDICT-LICENSE`.
