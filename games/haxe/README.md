# Your Haxe game can talk

Text goes in, a WAV comes out, and your character says it. The voice is made on the player's device, offline: 254 KB, no API key, nothing to install next to your game.

![A game character with the line: The ferry leaves at six. Next to him the code that makes him say it](preview.png)

**[Hear it now](https://kantiai.com/?utm_source=haxelib&utm_medium=listing)**: type a sentence and listen in your browser.

## Start

```sh
haxelib git kanti-tts https://github.com/kantiai/kanti-tts-haxe
```

In **HaxeFlixel** or **OpenFL**, add `<haxelib name="kanti-tts" />` to `Project.xml`. Then:

```haxe
import kanti.KantiSound;

KantiSound.make("The ferry leaves at six.", (sound, wav) -> {
	sound.play(); // or FlxG.sound.play(sound)
});
```

Without a framework, on C++:

```haxe
sys.io.File.saveBytes("line.wav", Kanti.wav("The ferry leaves at six."));
```

## Move the mouth

```haxe
// each frame, with the seconds since the line started
mouth.scale.y = 0.1 + Kanti.loudness(wav, seconds);
```

It runs from 0 to 1. `Kanti.duration(wav)` is the length in seconds.

## Good to know

- C++ and HTML5. hxcpp compiles the voice engine with your game, so there is no extra library to ship. HashLink and Neko are not supported.
- `Kanti.say` never holds up a frame. In OpenFL, Lime and HaxeFlixel your function runs on the main thread. In a plain C++ program without an event loop it runs on the voice's own thread.
- In a browser, start the first sound from a click or a key. Browsers block sound before that.
- Blank text calls your second function: `Kanti.say(text, onWav, onError)`.
- A seed gives the same line another reading: `Kanti.say(text, onWav, onError, 7)`.
- One voice, English only.

## Test

`test/Test.hx` speaks 50 sentences and compares every sample, on C++ and in Chromium.

## More

[Other engines](https://github.com/kantiai/kanti-sdk/tree/main/games) · [A voice of your own](https://kantiai.com/for-products/?utm_source=haxelib&utm_medium=listing)

Apache-2.0 for the code and the voice. Keep LICENSE, NOTICE and CMUDICT-LICENSE with your copy.
