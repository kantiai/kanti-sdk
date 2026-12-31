# Your Unreal Engine 5 characters can talk

Add one component to an Actor and call **Speak** with any English line, from Blueprints or C++. The voice is made on the player's computer, offline: no recordings, no API key, no server.

![A character with the line: The ferry leaves at six. Next to him the C++ code that makes him say it](https://raw.githubusercontent.com/kantiai/kanti-tts-unreal/main/preview.png)

**[Hear it now](https://kantiai.com/?utm_source=unreal&utm_medium=listing)**: type a sentence and listen in your browser.

## Start

For a C++ project with Unreal Engine 5:

```sh
cd YourGame
git clone https://github.com/kantiai/kanti-tts-unreal Plugins/Kanti
```

Regenerate the project files and build the editor. Then, in Blueprints:

1. Add a **Kanti Component** to an Actor that has a scene root.
2. Connect **BeginPlay** to **Speak** and type a line.
3. Bind **Loudness**, from 0 to 1, to the mouth morph target.

Or in C++:

```cpp
auto* Voice = GetOwner()->FindComponentByClass<UKantiComponent>();
if (Voice) {
    Voice->Loudness.AddDynamic(this, &UMyNPC::MoveMouth);
    Voice->Speak(TEXT("The ferry leaves at six."));
}
```

`MoveMouth` is a `UFUNCTION` that takes one float.

## What you get

| Name | What it does |
|---|---|
| `Speak` | Plays a line from the Actor. A new line replaces the old one |
| `Loudness` | Event with the level of the voice, from 0 to 1 |
| `Say` and `On Say` | The whole line as 16-bit mono samples at 24000 Hz, without playing it |
| `Stream` and `On Samples` | Blocks of samples while the line is being made |
| `Failed` | Event with `EmptyText` or `NoSpeech` |

The work runs on the thread pool, the events run on the game thread. Libraries for Win64, Mac and Linux (Intel and AMD) are included, and so is the C source in `Source/ThirdParty/KantiSource`. One voice, English only.

## More

[Other engines](https://github.com/kantiai/kanti-sdk/tree/main/games) · [A voice of your own](https://kantiai.com/for-products/?utm_source=unreal&utm_medium=listing)

Apache-2.0 for the code and the voice. Keep LICENSE, NOTICE and CMUDICT-LICENSE with your game.
