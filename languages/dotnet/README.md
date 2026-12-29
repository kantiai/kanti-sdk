# kanti-tts for C# / .NET (`Kanti.Tts`)

This is a .NET 8 P/Invoke binding (`Kanti.Tts`) over `libkanti`, which holds the engine and the voice in 254 KB. It has synchronous `Say`, `Wav` and `Stream` calls, `SayAsync` with a `CancellationToken`, and typed `KantiException` errors.

## Install

Clone the repository next to your project, build `libkanti`, and add a project reference:

```sh
git clone https://github.com/kantiai/kanti-sdk ../kanti-sdk
make -C ../kanti-sdk/languages/c
dotnet add reference ../kanti-sdk/languages/dotnet/Kanti.Tts/Kanti.Tts.csproj
```

Set `KANTI_LIB` to the full path of `languages/c/build/libkanti.so` (`libkanti.dylib` on macOS) when you run your app, or place the library beside the executable.

## Example

```csharp
using Kanti.Tts;

KantiEngine.WavToFile("Your coffee is ready.", "kanti.wav");
```

## Build from source and test

```sh
make -C languages/c
KANTI_LIB="$(pwd)/languages/c/build/libkanti.dylib" dotnet run --project languages/dotnet/Kanti.Tts.Tests -- languages/test/sentences.txt languages/test/expected.txt
```

## Licence

Apache-2.0. `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` are part of the package. Keep them with every copy.
