# Alfred reads it to you

Select a long email, press one key, and listen while you make coffee.

![What you type in Alfred, and what your Mac says](preview.png)

A small English voice for Alfred, 254 KB. It runs on your Mac, with no account and no network request when it speaks.

**[Hear it first](https://kantiai.com/?utm_source=alfred&utm_medium=listing)**: type a sentence and listen in your browser.

## Install

Download [Kanti-Tiny.alfredworkflow](https://github.com/kantiai/alfred-kanti-tts/releases/latest/download/Kanti-Tiny.alfredworkflow) and open it. You need Alfred 5 with the Powerpack. There is nothing else to install.

## Usage

| In Alfred | What happens |
|---|---|
| `kanti Your coffee is ready.` | Your Mac says it |
| `kanti` or `kantistop` | It stops |
| `kantiwav Your coffee is ready.` | A WAV file on your Desktop, 24 kHz |
| Universal Action **Read Aloud with Kanti** | Reads the selected text of any app |
| Hotkey (set your own) | The same with one key press |

You can change the keywords in the workflow's configuration.

## How it works

The workflow has no program in it, only scripts that you can read: [say.js](say.js) runs the voice in the JavaScript engine of macOS, and `afplay` plays it. That is why macOS has nothing to warn you about.

Speech starts in about a third of a second on an Apple silicon Mac. English only.

## Tested

[Every change runs on a Mac](.github/workflows/test.yml): the finished workflow is unpacked, and its scripts are run the way Alfred runs them. 50 sentences are compared sample for sample.

## Licence

Apache-2.0. The voice comes from the [Kanti SDK](https://github.com/kantiai/kanti-sdk), with `NOTICE` and `CMUDICT-LICENSE`.
