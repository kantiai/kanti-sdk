# Kanti TTS for Kotlin Multiplatform

**One line of `commonMain` code, and your app talks on Android, iPhone and desktop.** Text to speech (TTS) that works offline: the engine and a small English voice, 251 KB, are in the package. No API key, no server and no model to download.

[![Type a sentence and hear it made in your browser](https://raw.githubusercontent.com/kantiai/kanti-tts/main/assets/card.png)](https://kantiai.com/?utm_source=klibs&utm_medium=listing)

[Hear it at kantiai.com](https://kantiai.com/?utm_source=klibs&utm_medium=listing) · [All toolkits](https://github.com/kantiai/kanti-sdk) · [A voice of your own](https://kantiai.com/for-products/)

## Install

In `settings.gradle.kts`:

```kotlin
dependencyResolutionManagement {
    repositories {
        google()
        mavenCentral()
        maven("https://raw.githubusercontent.com/kantiai/kanti-tts-kmp/maven")
    }
}
```

In `build.gradle.kts`:

```kotlin
kotlin {
    sourceSets {
        commonMain.dependencies { implementation("com.kantiai:kanti-tts-kmp:1.1.0") }
    }
}
```

| System | Targets | Plays through |
|---|---|---|
| Android 5 and later | arm64, armv7, x86_64 | `AudioTrack` |
| iOS 13 and later | `iosArm64`, `iosSimulatorArm64`, `iosX64` | `AVAudioEngine` |
| Java 17 on Linux, Windows and macOS | x64 and arm64, also Alpine | `SourceDataLine` |

## Example

```kotlin
import com.kantiai.kmp.KantiTts

val pcm = KantiTts.say("Your coffee is ready.")
val wav = KantiTts.sayWav("Your coffee is ready.")
KantiTts.stream("Hello from Kanti Tiny.").collect { chunk -> println(chunk.size) }
KantiTts.speak("Your coffee is ready.")
```

## API

- `KantiTts.SAMPLE_RATE`: `24000`
- `KantiTts.DEFAULT_SEED`: `0x5EED1234`
- `KantiTts.say(text, seed?)`: suspending call returning 24 kHz mono 16-bit `ShortArray`
- `KantiTts.sayWav(text, seed?)`: suspending call returning a 24 kHz mono 16-bit WAV `ByteArray`
- `KantiTts.stream(text, seed?)`: Kotlin `Flow<ShortArray>` delivering 192-sample chunks on `Dispatchers.Default`
- `KantiTts.speak(text, seed?)`: plays audio through `AudioTrack` (Android), `AVAudioEngine` (iOS), or `SourceDataLine` (JVM)
- `KantiTts.stop()`: stops active playback
- Empty or whitespace text throws `KantiException(ErrorCode.EMPTY_TEXT)`. One call takes up to about 1,000 characters. Give a longer text in parts.

## Build from source

Run the tests from this folder:

```sh
./test/run.sh
```

## Licence

Apache-2.0. Ship `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` with your app.
