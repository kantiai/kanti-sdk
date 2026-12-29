# kanti-tts for Nim

`kanti_tts` is a Nim module that compiles the Kanti Tiny engine and voice (254 KB) into your program with `{.compile.}`.

## Install

Clone the repository and add the module folder to the compiler's path:

```sh
git clone https://github.com/kantiai/kanti-sdk
nim c -r -d:release --path:kanti-sdk/languages/nim/src hello.nim
```

## Example

```nim
import kanti_tts

wavToFile("Your coffee is ready.", "kanti.wav")
```

## Build from source and test

```sh
nim c -r -d:release --path:languages/nim/src languages/nim/test/test_kanti.nim languages/test/sentences.txt languages/test/expected.txt
```

## Licence

Apache-2.0. Keep `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` with every distribution.
