# Talking characters for your Fortnite island

Paste a script, get one voice file per line and a Verse device that plays the lines and drives a mouth. No recording and no API key.

![A character with the line: The ferry leaves at six. Next to him the Verse code that makes him say it](preview.png)

**[Hear the voice](https://kantiai.com/?utm_source=uefn&utm_medium=listing)**: type a sentence and listen in your browser.

## Start

1. [Download this repository](https://github.com/kantiai/kanti-tts-uefn/archive/refs/heads/main.zip) and open `voice-line-baker.html` in your browser. It works offline.
2. Paste your dialogue, one `Name: line` per row. Press **Bake voice lines**, listen, then **Download ZIP**.
3. In UEFN, drag the WAV files into the Content Browser. Add one Audio Player device per file, choose its sound and set it to **Everyone**.
4. Add `kanti_lines.verse` from the ZIP to your project and choose **Build Verse Code**. Place the device and fill **Players** in the order written in the file.
5. Start the island. **FirstLine** plays by itself. Set it to 0 to start lines only from your own code:

```verse
guide := class(creative_device):
    @editable
    Lines : kanti_lines = kanti_lines{}

    OnBegin<override>()<suspends>:void =
        Lines.PlayLine(2)
```

`example/Guide.verse` is a whole device with a moving mouth: it waits for `Lines.Loudness` and scales a prop 25 times a second.

See Epic's page on [importing custom audio](https://dev.epicgames.com/documentation/fortnite/importing-custom-audio-in-unreal-editor-for-fortnite). One voice, English only.

## More

[The same tool on GitHub](https://github.com/kantiai/kanti-tts-baker) · [Other engines](https://github.com/kantiai/kanti-sdk/tree/main/games) · [A voice of your own](https://kantiai.com/for-products/?utm_source=uefn&utm_medium=listing)

Apache-2.0 for the code and the voice. Keep LICENSE, NOTICE and CMUDICT-LICENSE with your island.
