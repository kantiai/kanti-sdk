# Kanti Tiny for n8n (`n8n-nodes-kanti-tts`)

This n8n community node turns any text item into a 24 kHz mono WAV attachment. The voice runs inside n8n in WebAssembly, so it needs no API key.

## Install

Pack the node from a clone and install it into your n8n folder:

```sh
git clone https://github.com/kantiai/kanti-sdk
mkdir -p ~/.n8n/nodes
npm pack ./kanti-sdk/addons/n8n --pack-destination ~/.n8n/nodes
cd ~/.n8n/nodes
npm install ./n8n-nodes-kanti-tts-1.0.0.tgz
```

Restart n8n, and **Kanti Tiny TTS** appears in the node list.

## Example

Wire any Trigger or Set node into **Kanti Tiny TTS**, pass `{{ $json.summary }}` as **Text**, and forward the `data` binary WAV attachment to Telegram, Slack, Email, or S3.

## Build from source

```sh
./core/wasm/build.sh && node n8n/build.js && node n8n/test/proof.js
```

## Licence

Apache-2.0. Includes `NOTICE` and `CMUDICT-LICENSE`.
