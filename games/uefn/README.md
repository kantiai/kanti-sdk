# Kanti Tiny for UEFN

Open baker/kanti-lines.html. Paste dialogue and download the ZIP. Drag WAVs into the Content Browser. Set each Audio Player device to a matching sound and Everyone. Add kanti_lines.verse to your project, build Verse, place the device and fill Players in the file order listed in the comments. FirstLine plays on game start. Set it to zero to trigger only from your own code.

```verse
guide := class(creative_device):
    @editable
    Lines : kanti_lines = kanti_lines{}
    OnBegin<override>()<suspends>:void =
        Lines.PlayLine(2)
```

See example/Guide.verse for imports. Build the player and WAV files from the `games` folder with `baker/kanti-lines baker/example/script.csv out/`. Long lines use several devices. [UEFN audio import](https://dev.epicgames.com/documentation/fortnite/importing-custom-audio-in-unreal-editor-for-fortnite).

For a talking guide, set FirstLine to zero. Add example/Guide.verse and assign Lines and a movable mouth prop. The guide plays line 2 and follows the baked Loudness event at 25 Hz.
