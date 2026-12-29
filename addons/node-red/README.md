# Kanti Tiny for Node-RED (`node-red-contrib-kanti-tts`)

This Node-RED node turns `msg.payload` text into a 24 kHz mono WAV `Buffer` or `Int16Array` PCM. The voice runs inside Node-RED in WebAssembly, so it needs no API key.

## Install

```sh
cd ~/.node-red
npm install node-red-contrib-kanti-tts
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
