# Kanti Tiny for Kotlin Multiplatform

This package gives you one `commonMain` Kotlin API for Android (JNI, 16 KB page-aligned), iOS (`cinterop` and `AVAudioEngine`) and the JVM. The engine and the voice are plain C99, take 254 KB and make 24 kHz mono 16-bit PCM.

## Install

From your app's folder, build the package into your local Maven repository. You need the Android SDK with NDK 27.1.12297006 and CMake 3.22.1, and Xcode for the iOS targets.

```sh
git clone https://github.com/kantiai/kanti-sdk ../kanti-sdk
./gradlew -p ../kanti-sdk/phones/kmp publishToMavenLocal
```

Then add `mavenLocal()` to the `repositories` block under `dependencyResolutionManagement` in `settings.gradle.kts`, and add the dependency to your `commonMain` source set in `build.gradle.kts`:

```kotlin
commonMain.dependencies {
    implementation("com.kantiai:kanti-tts-kmp:1.0.1")
}
```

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
- Empty or whitespace text throws `KantiException(ErrorCode.EMPTY_TEXT)`. Long text is split automatically by the engine.

## Build from source

Run the tests from this folder:

```sh
./test/run.sh
```

## Licence

Apache-2.0. Ship `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` with your app.
