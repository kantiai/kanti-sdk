# Kanti Tiny for Processing

This JNI library gives Processing 4 sketches a voice. `speak` plays a line without blocking the sketch, and `sayFloats` returns the samples as floats.

## Install

Build the library with JDK 17. Set `JAVA_HOME` to your JDK.

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/addons
./processing/build.sh
```

Then copy the `processing` folder to `libraries/KantiTinyTTS` in your Processing sketchbook.

## Example

```java
import com.kantiai.processing.KantiTTS;
KantiTTS kanti = new KantiTTS();
kanti.speak("Hello from Processing.");
float[] samples = kanti.sayFloats("Ready.");
```

## Build from source

```sh
./processing/build.sh
```

## Licence

Apache-2.0. Includes `NOTICE` and `CMUDICT-LICENSE`.
