# Kanti Tiny: offline text to speech for Unity

Kanti Tiny turns English text into speech on the player's device. The voice is inside the package. There is no server, no API key and no model to download.

## Try it

1. Open `Demo/KantiTinyDemo.unity` and press Play.
2. Type a line and press Speak, or press one of the ready lines.

## Give your character a voice

1. Add **Kanti Say** to the character. Unity adds an AudioSource with it.
2. Add **Kanti Mouth** to the mouth or jaw Transform. The scale in the scene is the closed mouth. Set **Open Scale** to the scale of the open mouth.
3. Call `Speak`:

```csharp
using KantiTiny;
using UnityEngine;

public class Shopkeeper : MonoBehaviour
{
    [SerializeField] KantiSay voice;

    async void OnTriggerEnter(Collider other)
    {
        await voice.Speak("Welcome back, captain.");
    }
}
```

No code: choose `KantiSay.Play` in a Button's On Click list and type the line there.

## Kanti Say

| Member | What it does |
|---|---|
| `Task Speak(string text)` | Speaks a line and replaces the one before it. The task ends when the sound starts. |
| `void Play(string text)` | The same, for Buttons and other UnityEvents. Errors go to the Console. |
| `void Stop()` | Stops the line, or drops one that is still being made. |
| `bool IsSpeaking` | True while a line is playing. |
| `UnityEvent<float> loudness` | Called every frame while a line plays, from 0 to 1. Use it for lights, subtitles or your own mouth rig. |
| `Task<short[]> Say(string text)` | Makes the samples without playing them. 16-bit mono at 24,000 Hz. |
| `Task Stream(string text, Action<short[]> onSamples)` | Hands over blocks of samples as they are made. |

`Voice.Say` and `Voice.Stream` do the same without a component.

The sound goes through a normal AudioSource, so volume, 3D position, mixer groups and effects work as usual.

## Other characters

There is one English voice. Change **Pitch** on the AudioSource to make another character from it. About 0.8 gives a bigger character and 1.3 a smaller one. Pitch also changes the speed.

## Blend shapes

```csharp
voice.loudness.AddListener(v => face.SetBlendShapeWeight(jawOpen, v * 100));
```

## Good to know

- `Stream` calls you on a worker thread, except on the web. Change Unity objects on the main thread only.
- Empty text raises `ArgumentException`.
- The last argument of every speech method is a seed. The same text and seed give the same samples.
- One line is made at a time. When several characters start together, the lines wait for each other.
- Kanti Tiny writes nothing to disk and makes no network requests.

## Platforms

| Platform | What is included |
|---|---|
| Windows | 64-bit Intel and AMD |
| macOS | Apple silicon and Intel |
| Linux | 64-bit Intel and AMD |
| Android | ARM64 and ARMv7 |
| iOS | C source that Unity adds to the Xcode project |
| WebGL | WebAssembly in a web worker. Start the first line from a click, because browsers block sound before one. |

Consoles and Windows on ARM are not included.

The demo scene works in the Built-in Render Pipeline and in URP. The voice does not depend on a render pipeline.

## When you ship

The code and voice are under Apache-2.0. Put NOTICE and CMUDICT-LICENSE in your credits or licence screen.

## Help

desk@kantiai.com
https://kantiai.com
