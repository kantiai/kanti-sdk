# Kanti Tiny: your editor reads to you

A small English voice that speaks offline in VS Code, Cursor and Windsurf. 254 KB.

**[Hear it](https://kantiai.com/?utm_source=vscode&utm_medium=listing)**: type a sentence and listen in your browser.

Start a long build and look away. You hear when it is done, whether it passed, and the first error in the open file if it did not. The voice runs on your computer, with no account, no API key and no network request.

![The editor reading an error aloud](https://raw.githubusercontent.com/kantiai/kanti-tts-vscode/main/preview.png)

## Quick start

1. Install the extension.
2. Select some text and press `Ctrl+Alt+K` (`Cmd+Alt+K` on a Mac).
3. Run a task that takes five seconds or more, and wait for the voice.

## What it does

| Command | Keys | What you hear |
|---|---|---|
| Kanti: Read Selection Aloud | `Ctrl+Alt+K` / `Cmd+Alt+K` | The selected text, or the current line |
| Kanti: Read Error Line | `Ctrl+Alt+E` / `Cmd+Alt+E` | The error or warning at the cursor |
| Kanti: Read Next Error in File | | Jumps to the next error and reads it |
| Kanti: Stop Speaking | `Ctrl+Alt+X` / `Cmd+Alt+X` | Silence |
| Kanti: Speak Text... | | Any line you type |
| Kanti: Export Selection to WAV | | Saves a 24 kHz WAV file |
| Kanti: Toggle Long Task Announcements | | Turns the build voice on or off |

Good for long builds, proofreading and accessibility. English only.

## Settings

| Setting | Default | What it does |
|---|---|---|
| `kanti.announceTasks` | on | Speak when a long task ends |
| `kanti.taskMinSeconds` | 5 | Stay quiet for shorter tasks |
| `kanti.readErrorOnFailure` | on | Read the first error in the open file after a failed task |
| `kanti.maxCharacters` | 12000 | The most text read at once |

## For other extensions

```js
const kanti = await vscode.extensions.getExtension("kantiai.kanti-tts").activate();
await kanti.speak("Tests passed in 14 seconds.");
```

## More

- A voice made for your product: https://kantiai.com/for-products/
- The same voice for other editors, apps, languages and game engines: https://github.com/kantiai/kanti-sdk

Apache-2.0. See `NOTICE` and `CMUDICT-LICENSE`.
