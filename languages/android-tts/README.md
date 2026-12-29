# Android System Voice (`TextToSpeechService`) Note

This note explains how to ship Kanti Tiny as a system-wide Android text-to-speech engine selectable under Android Settings -> Accessibility -> Text-to-speech output.

## Architecture

An Android system TTS engine is an APK hosting a `Service` subclass of `android.speech.tts.TextToSpeechService`, backed by `libkanti.so` via JNI.

1. **Manifest declaration (`AndroidManifest.xml`)**:
   - Export the service with intent filter `android.intent.action.TTS_SERVICE` and `<meta-data android:name="android.speech.tts" android:resource="@xml/tts_engine" />`.
2. **Audio callback (`onSynthesizeText`)**:
   - Call `callback.start(24000, AudioFormat.ENCODING_PCM_16BIT, 1)`.
   - Invoke JNI `nativeStream(text, seed, listener)` which calls `kanti_stream(...)`.
   - In each 192-sample (8 ms) callback, check an `AtomicBoolean stopped` flag (set in `onStop()`): return non-zero from the C callback to abort `kanti_stream` cleanly.
   - Otherwise forward the little-endian PCM byte array to `callback.audioAvailable(bytes, 0, bytes.length)`.
   - Finish with `callback.done()` (or `callback.error()` on failure).
3. **Language queries**:
   - Implement `onIsLanguageAvailable("eng", "USA", "")` returning `TextToSpeech.LANG_COUNTRY_AVAILABLE`, and `onGetLanguage()` returning `new String[]{"eng", "USA", ""}`.
4. **Native shared libraries (`jniLibs/`)**:
   - Compile `languages/c/src/kanti_lib.c`, `languages/engine/kt.c`, `languages/engine/g2p.c`, and the JNI bridge with the Android NDK (or `zig cc`) for `arm64-v8a`, `armeabi-v7a`, and `x86_64` using `-O3 -std=c99 -ffp-contract=off -DKT_WEIGHTS='"kt_weights.h"'`.
   - Note: `kanti_stream` uses static engine state serialised by a mutex; Android invokes `onSynthesizeText` sequentially on its dedicated synthesis thread.

## Licence

Apache-2.0. Keep `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` in your app assets or `META-INF`.
