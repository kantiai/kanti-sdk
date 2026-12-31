# Kanti Reader for Windows

Paste a text, press Read, and listen. The sentence you hear is marked, so your eyes can follow.

![Kanti Reader marks the sentence it is reading](preview.png)

**[Hear the voice](https://kantiai.com/?utm_source=windows-reader&utm_medium=listing)**: type a sentence and listen in your browser.

## What it does

- Reads any text aloud, from the sentence at the cursor or only the part you marked.
- Saves the whole text as an audio file, for a walk or a drive.
- Opens text files. Drop one on the window, or choose Kanti Reader in "Open with".
- Works without the internet. There is no account, and your text stays on your computer.

| Key | What happens |
|---|---|
| F5 | Read |
| Esc | Stop |
| Ctrl+S | Save as audio |
| Ctrl+O | Open a file |

## Get it

The app is made for the Microsoft Store, where it is not listed yet. Until then you can build it. You need Visual Studio with the C++ and clang parts, and Python with Pillow:

```powershell
git clone https://github.com/kantiai/kanti-reader-windows
cd kanti-reader-windows
.\build.ps1
.\build\x64\KantiReader.exe
```

It needs Windows 10 version 1809 or newer, on an Intel, AMD or ARM computer. The voice speaks English. The program file has everything in it, the voice as well.

## How it is tested

Each change builds the package and installs it on Windows the way the Store does. Then a script pastes a text, presses the keys, checks which sentence is marked, records the sound card and opens the saved audio file. The same package is installed on Windows for ARM. Microsoft's App Certification Kit checks it too.

## Other ways to listen

One more voice for every Windows program: [Kanti Tiny voice for Windows](https://github.com/kantiai/kanti-tts-windows). All the others are in the [Kanti SDK](https://github.com/kantiai/kanti-sdk).

Apache License 2.0. The pronunciations use the CMU Pronouncing Dictionary, see `CMUDICT-LICENSE`.
