# Kanti Tiny for Google Docs and Google Sheets

This add-on reads selected Docs paragraphs or Sheets cells aloud from a sidebar. The voice is embedded in the sidebar as WebAssembly, so your text goes to no other service.

## Install

Build the add-on and push it to an Apps Script project of your own with [clasp](https://github.com/google/clasp):

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/addons
node google-workspace/build.js
mkdir kanti-docs && cd kanti-docs
npx @google/clasp login
npx @google/clasp create --type docs --title "Kanti Tiny"
cp ../google-workspace/dist/{Code.gs,Sidebar.html,appsscript.json} .
npx @google/clasp push --force
```

## Example

Open **Extensions > Kanti Tiny > Open Kanti Tiny Voice Sidebar**, select cells or paragraphs, and click **Pull Selection** then **Speak**.

## Build from source

```sh
./core/wasm/build.sh && node google-workspace/build.js && node google-workspace/test/proof.js
```

## Licence

Apache-2.0. Includes `NOTICE` and `CMUDICT-LICENSE`.
