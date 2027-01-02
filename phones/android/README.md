# Kanti Tiny for Android (Kotlin)

This Kotlin package speaks English text on Android. The engine and the voice are plain C99, take 251 KB and make 24 kHz mono 16-bit PCM.

The AAR contains the CMake sources and native libraries for `arm64-v8a`, `armeabi-v7a` and `x86_64`, aligned to 16 KB pages.

## Install

From your app's folder, build the AAR into your local Maven repository. You need the Android SDK with NDK 27.1.12297006 and CMake 3.22.1.

```sh
git clone https://github.com/kantiai/kanti-sdk ../kanti-sdk
./gradlew -p ../kanti-sdk/phones/android publishToMavenLocal
```

Then add `mavenLocal()` to the `repositories` block under `dependencyResolutionManagement` in `settings.gradle.kts`, and add the dependency to `build.gradle.kts`:

```kotlin
dependencies {
    implementation("com.kantiai:kanti-tts:1.1.0")
}
```

## Example

```kotlin
import com.kantiai.tts.KantiTts

val pcm: ShortArray = KantiTts.say("Your coffee is ready.")
val wav: ByteArray = KantiTts.sayWav("Your coffee is ready.")
KantiTts.stream("Hello from Kanti Tiny.").collect { chunk -> /* 192 samples */ }
KantiTts.speak("Your coffee is ready.")
KantiTts.speak("Please listen carefully.", speed = 0.8f)
```

## API

- `KantiTts.SAMPLE_RATE`: `24000`
- `KantiTts.DEFAULT_SEED`: `0x5EED1234`
- `KantiTts.say(text, seed?)`: suspending call returning 24 kHz mono 16-bit `ShortArray`
- `KantiTts.sayWav(text, seed?)`: suspending call returning a 24 kHz mono 16-bit WAV `ByteArray`
- `KantiTts.stream(text, seed?)`: Kotlin `Flow<ShortArray>` delivering 192-sample chunks on `Dispatchers.Default` (plus a callback overload)
- `KantiTts.speak(text, seed?)`: synthesizes off the UI thread and plays audio through `AudioTrack`
- All four also take a speed: `say(text, speed, seed?)`, `sayWav(text, speed, seed?)`, `stream(text, speed, seed?)` and `speak(text, speed, seed?)`. `speed` goes from 0.5, half as fast, to 2, twice as fast. The pitch stays the same. At 1, the default, you get the normal reading. Values beyond that range are held at its ends.
- `KantiTts.stop()`: stops active playback
- Empty or whitespace text throws `KantiException` with `ErrorCode.EMPTY_TEXT`. Long text is split after a sentence and spoken to its end.

## Build from source

Run the tests from this folder:

```sh
./test/run.sh
```

## Licence

Apache-2.0. Ship `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` with your app.
