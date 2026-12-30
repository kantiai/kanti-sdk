# Kanti Tiny WordPress Block ("Listen to this post")

This Gutenberg block (`kantiai/listen-post`) lets visitors listen to a post. The speech is made in the visitor's browser with WebAssembly, so it puts no load on your server and needs no API key.

## Install

Build the plugin with Node:

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/addons
node wordpress/build.js
```

Upload `wordpress/dist/kanti-listen-block-1.0.1.zip` in **WordPress Admin > Plugins > Add New > Upload Plugin** and activate it.

## Example

Add the **Listen to this post (Kanti Tiny)** block at the top of any post in the block editor.

## Build from source

```sh
./core/wasm/build.sh && node wordpress/build.js && node wordpress/test/proof.js
```

## Licence

WordPress PHP wrapper: GPL-3.0-or-later. Kanti Tiny engine: Apache-2.0. Includes `NOTICE` and `CMUDICT-LICENSE`.
