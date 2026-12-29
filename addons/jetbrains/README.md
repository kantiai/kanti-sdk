# Kanti Tiny for JetBrains IDEs

This plugin adds a voice to IntelliJ IDEA, PyCharm, WebStorm, GoLand, Rider, CLion and Android Studio. It works offline and needs no API key.

## What it does

- **Read Selection Aloud** (`Ctrl+Alt+K`): speaks selected text or the current editor line on a background thread.
- **Read Error Line** (`Ctrl+Alt+E`): speaks the error or warning highlight on the caret line.
- **Run, Build, and Test Announcements**: listens to `ExecutionListener` and announces when a long run or test finishes with pass or fail exit code.
- **Stop Speaking** (`Ctrl+Alt+X`): halts audio playback immediately via `javax.sound.sampled`.

## Install

Build the plugin with JDK 17 and the Kotlin compiler. Set `JAVA_HOME` to your JDK, and `KOTLINC` if `kotlinc` is not on your path.

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/addons
./jetbrains/build.sh
```

In the IDE, choose **Settings > Plugins > Install Plugin from Disk...** and select `jetbrains/dist/kanti-tts-jetbrains-1.0.0.zip`.

## Example

```kotlin
import com.kantiai.jetbrains.KantiNative
import java.nio.file.Files
import java.nio.file.Path

val wav = KantiNative.sayWav("Build finished in 12 seconds.")
Files.write(Path.of("build-done.wav"), wav)
```

## Build from source

`./jetbrains/build.sh` also runs the tests. To build with the Gradle IntelliJ Platform plugin instead, run `gradle buildPlugin` in `jetbrains`.

## Licence

Apache-2.0. Includes `NOTICE` and `CMUDICT-LICENSE`.
