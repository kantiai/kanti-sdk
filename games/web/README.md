# Shared browser voice

The browser packages embed the kanti-tts npm browser entry. The worker contains the voice, so the game can load from local files. Use the player from a click, tap or key press.

```js
const voice = Kanti.attach(level => mouth.scaleY = 1 + level * 4)
button.onclick = async () => {
  await voice.speak("The ferry leaves at six.")
  voice.stop()
}
```

To refresh from the web SDK run `sh web/sync.sh /path/to/npm`, then `python3 web/build.py`, `python3 baker/build.py` and `python3 unity/plugin.py`. Each target uses the shared voice worker. The file version uses classic worker startup. The loader needs WebAssembly, Blob workers, DecompressionStream and Web Audio.
