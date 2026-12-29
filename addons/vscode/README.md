# Kanti Tiny for VS Code, Cursor, and Windsurf

This extension gives VS Code, Cursor and Windsurf a voice. It runs offline in WebAssembly, with no API key and no native binaries.

## What it does

- **Read Selection Aloud** (`Ctrl+Alt+K` / `Cmd+Alt+K`): reads selected text or the current line from the editor or context menu.
- **Long Task, Build, and Test Announcements**: watches VS Code tasks and announces when a long build or test run ends, stating pass or fail status and duration.
- **Read Error Line** (`Ctrl+Alt+E` / `Cmd+Alt+E`): reads the active error or warning diagnostic at the cursor, or jumps to the next error in the file.
- **Export Selection to WAV**: saves a 24 kHz mono 16-bit WAV file directly from your selection.

## Install

Build the extension with Node and install the file:

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/addons
node vscode/build.js
code --install-extension vscode/dist/kanti-tts-1.0.0.vsix
```

In Cursor use `cursor`, and in Windsurf use `windsurf`, in place of `code`.

## Example (Extension API)

```js
const ext = vscode.extensions.getExtension("kantiai.kanti-tts");
const kanti = await ext.activate();
const wav = await kanti.sayWav("Build finished with zero errors.");
await kanti.speak("Tests passed in 14 seconds.");
```

## Build from source

```sh
node vscode/build.js && node vscode/test/proof.js
```

## Licence

Apache-2.0. Includes `NOTICE` and `CMUDICT-LICENSE`.
