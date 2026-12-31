# Your libGDX characters can talk

One object, one call per frame, and your NPC says any line you type. The voice is made on the player's computer, offline: 254 KB for each system, no API key, no model to download.

![A game character with the line: The ferry leaves at six. Next to him the code that makes him say it](preview.png)

**[Hear it now](https://kantiai.com/?utm_source=libgdx&utm_medium=listing)**: type a sentence and listen in your browser.

## Start

In the `build.gradle` of your desktop project (`lwjgl3`, or `core` for a desktop-only game):

```gradle
repositories { maven { url 'https://jitpack.io' } }
dependencies { implementation 'com.github.kantiai:kanti-tts-libgdx:v1.0.1' }
```

Projects from gdx-liftoff have the JitPack line already.

```java
import com.kantiai.gdx.KantiVoice;

KantiVoice captain;

public void create() {
    captain = new KantiVoice();
    captain.speak("The ferry leaves at six.");
}

public void render() {
    float mouth = captain.update();   // 0 to 1 while he speaks
    // draw him with an open mouth of that size
}

public void dispose() {
    captain.dispose();
}
```

[`example/Captain.java`](example/Captain.java) is a whole small game with a talking face.

## The rest of it

| You want to | Do this |
|---|---|
| Say something else | Call `speak` again. The old line stops |
| Stop | `captain.stop()` |
| Go on when a line ends | `captain.setOnEnd(() -> ...)` |
| Know if he is talking | `captain.isSpeaking()` |
| Place him in the room | `setVolume(0.6f)` and `setPan(-0.5f)`, also while he talks |
| Make a giant or a mouse | `setPitch(0.8f)` or `setPitch(1.3f)` before the line |
| Give a line another reading | `captain.speak("...", 7)` |

The voice works on its own thread and plays through `Gdx.audio`, so your frames keep running. Blank text throws `IllegalArgumentException`.

Desktop games with the LWJGL backend: Windows, macOS and Linux, Java 8 or later. For Android use [kanti-tts-android](https://github.com/kantiai/kanti-tts-android). The web and iOS backends are not supported. One voice, English only.

## Test

`test/run.sh` starts the real libGDX without a window, with its OpenAL sound system. It speaks 50 sentences and compares every sample, plays one line to its end, cuts one short and tries blank text.

## More

[Java without libGDX](https://github.com/kantiai/kanti-tts-java) · [Other engines](https://github.com/kantiai/kanti-sdk/tree/main/games) · [A voice of your own](https://kantiai.com/for-products/?utm_source=libgdx&utm_medium=listing)

Apache-2.0 for the code and the voice. Keep LICENSE, NOTICE and CMUDICT-LICENSE with your copy.
