# Kanti Tiny for Ableton Max for Live

This Node for Max device makes English vocal cues and writes them into a Max `buffer~`, ready for chopping, vocoding or live triggering in Ableton Live.

## Install

Clone the repository:

```sh
git clone https://github.com/kantiai/kanti-sdk
```

Open `addons/max-for-live/kanti-tiny.maxpat` in Max. You can also save it as a Max for Live Instrument (`.amxd`) next to `kanti-m4l.js` and the `wasm` folder.

## Example

Send `say Drop the bass in four bars` to `[node.script kanti-m4l.js]` to populate `[buffer~ kanti_voice]`.

## Build from source

```sh
./core/wasm/build.sh && node max-for-live/test/proof.js
```

## Licence

Apache-2.0. Includes `NOTICE` and `CMUDICT-LICENSE`.
