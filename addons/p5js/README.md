# Kanti Tiny for p5.js

This add-on gives a p5.js sketch a voice in WebAssembly. `getLevel()` returns the loudness while it speaks, so your drawing can follow the sound.

## Install

Clone the repository and copy the three files into your sketch folder:

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/addons
cp p5js/p5.kanti.js p5js/kanti-wasm.mjs p5js/wasm/kanti.wasm /path/to/sketch/
```

## Example

```js
import { loadKanti } from "./p5.kanti.js";
const kanti = await loadKanti("./kanti.wasm");
await kanti.speak("Click anywhere to hear Kanti Tiny.");
const mouthSize = 40 + kanti.getLevel() * 140;
```

## Build from source

```sh
./core/wasm/build.sh && node p5js/test/proof.mjs
```

## Licence

Apache-2.0. Includes `NOTICE` and `CMUDICT-LICENSE`.
