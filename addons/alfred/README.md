# Kanti Tiny for Alfred

This Alfred workflow speaks text with the keyword `kanti <text>`. It also adds a Universal Action, **Read with Kanti Tiny**, for selected text. The workflow contains the engine and the voice.

## Install

Build the workflow and open it to import it into Alfred 5:

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/addons
make -C core/native cli
./alfred/build.sh
open alfred/dist/kanti-tts.alfredworkflow
```

## Example

```text
kanti Your coffee is ready.
```

## Build from source

```sh
make -C core/native cli && ./alfred/build.sh && ./alfred/test/proof.sh
```

## Licence

Apache-2.0. Includes `NOTICE` and `CMUDICT-LICENSE`.
