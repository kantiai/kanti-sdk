# kanti-tts for Java / Maven

There are two Java bindings, and both carry the 254 KB engine and voice:

- `com.kantiai.kanti.Kanti` uses JNI and runs on Java 8 and later. It compiles the C99 engine into `libkanti_jni`.
- `com.kantiai.kanti.KantiFFM` uses the Foreign Function and Memory API over `libkanti` and needs Java 22 or later.

## Install

Build the classes and the native library from a clone. `make` finds the JDK through `JAVA_HOME` or `javac` on your path.

```sh
git clone https://github.com/kantiai/kanti-sdk
make -C kanti-sdk/languages/java all
javac -cp kanti-sdk/languages/java/build/classes Hello.java
java -Djava.library.path=kanti-sdk/languages/java/build -cp kanti-sdk/languages/java/build/classes:. Hello
```

For a Maven project, run `mvn -f kanti-sdk/languages/java/pom.xml install` once to put the classes in your local repository, and then add the dependency. Your app still needs `-Djava.library.path` to find `libkanti_jni`.

```xml
<dependency>
  <groupId>com.kantiai</groupId>
  <artifactId>kanti-tts-java</artifactId>
  <version>1.0.1</version>
</dependency>
```

## Example

```java
import com.kantiai.kanti.Kanti;
import java.nio.file.Paths;

public class Hello {
    public static void main(String[] args) throws Exception {
        Kanti.wavToFile("Your coffee is ready.", Paths.get("kanti.wav"));
    }
}
```

## Build from source and test

```sh
make -C languages/java test
```

## API

- `Kanti.SAMPLE_RATE` is `24000`; `Kanti.DEFAULT_SEED` is `0x5EED1234`.
- `Kanti.say(text [, seed])` returns `short[]` (24 kHz mono signed 16-bit PCM).
- `Kanti.stream(text [, seed], onSamples)` delivers chunks of up to 192 samples; return `false` to abort early.
- `Kanti.wav(text [, seed])` returns WAV `byte[]`.
- `Kanti.sayAsync(text)` and `Kanti.speakAsync(text)` run synthesis and playback off the caller thread.
- Empty or whitespace-only text throws `KantiException` with `KantiException.ERR_EMPTY_TEXT`.

## Licence

Apache-2.0. Keep `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` with every distribution.
