# Kanti Tiny voice lines

Open kanti-lines.html directly in a recent browser. Drop a CSV or paste dialogue. Choose Bake voice lines, preview a clip and download the ZIP. The preview mouth uses the same levels as the exported track. The page includes the voice and works offline. For the command line keep the SDK folders together and use Node 22.

```sh
export PATH="$PWD/baker:$PATH"
printf 'character,text\n' > script.csv
echo 'Mira,"Hello, captain."' >> script.csv
kanti-lines script.csv out/
ls out/
```

Each line gets a number starting at 1. Use character names for file names. All characters use the same English voice. The baker targets -21 dBFS active RMS, softens peaks and splits long clips near quiet sections before 295 seconds. WAV is mono PCM16 at 24000 Hz. Use lines.json to read mouth levels every 40 ms, dividing each byte by 255. Luau and Verse players use the same numbers. Baking into an existing folder replaces matching files.

Rebuild the offline page from the `games` folder with `python3 baker/build.py`. It uses the shared kanti-tts browser worker. For the raw samples use `await Kanti.say(text)` in the page.
