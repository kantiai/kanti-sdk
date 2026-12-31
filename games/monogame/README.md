# Your MonoGame characters can talk

One object, one call per frame, and your NPC says any line you type. The voice is made on the player's computer, offline: 254 KB for each system, no API key, no model to download.

![A game character with the line: The ferry leaves at six. Next to him the code that makes him say it](https://raw.githubusercontent.com/kantiai/kanti-tts-monogame/main/preview.png)

**[Hear it now](https://kantiai.com/?utm_source=nuget&utm_medium=monogame)**: type a sentence and listen in your browser.

## Start

In the folder of your game:

```sh
dotnet add package Kanti.MonoGame
```

```csharp
using Kanti.MonoGame;

readonly KantiVoice captain = new();

protected override void LoadContent()
{
    captain.Speak("The ferry leaves at six.");
}

protected override void Update(GameTime time)
{
    captain.Update();
    mouthHeight = 6 + 60 * captain.Loudness;   // 0 to 1 while he speaks
    base.Update(time);
}
```

[`example/Captain.cs`](https://github.com/kantiai/kanti-tts-monogame/blob/main/example/Captain.cs) is a whole small game with a talking face. Try it with `dotnet run --project example`.

## The rest of it

| You want to | Do this |
|---|---|
| Say something else | Call `Speak` again. The old line stops |
| Stop | `captain.Stop()` |
| Go on when a line ends | `captain.Ended += (_, _) => ...` |
| Know if he is talking | `captain.IsSpeaking` |
| Place him in the room | `Volume` and `Pan`, also while he talks |
| Make a giant or a mouse | `Pitch = -0.3f` or `Pitch = 0.4f` before the line |
| Give a line another reading | `captain.Speak("...", 7)` |

The voice works on its own thread and plays through `SoundEffect`, so your frames keep running. Blank text throws `ArgumentException`.

MonoGame 3.8.1 or later on .NET 8, for desktop games on Windows, macOS and Linux. One voice, English only.

## Test

`sh test/run.sh` packs the library, installs it in a new program and runs it on the real MonoGame sound system. It speaks 50 sentences and compares every sample, plays one line to its end, cuts one short and tries blank text.

## More

[C# without MonoGame](https://github.com/kantiai/kanti-tts-dotnet) · [Other engines](https://github.com/kantiai/kanti-sdk/tree/main/games) · [A voice of your own](https://kantiai.com/for-products/?utm_source=nuget&utm_medium=monogame)

Apache-2.0 for the code and the voice. Keep LICENSE, NOTICE and CMUDICT-LICENSE with your copy.
