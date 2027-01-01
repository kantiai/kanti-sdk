# kanti-tts for Go

A small English voice that speaks offline, 251 KB. Text to speech (TTS) for Go programs, with no server, no API key and no download while it runs.

[Hear it at kantiai.com](https://kantiai.com/?utm_source=pkg.go.dev&utm_medium=listing)

The module contains the engine and the voice, and it has two backends:

- With `CGO_ENABLED=1` (the default) it compiles the Kanti Tiny C99 engine through cgo.
- With `CGO_ENABLED=0` it runs the embedded `kanti.wasm` through `wazero`, so no C compiler is needed.

## Install

```sh
go get github.com/kantiai/kanti-sdk/languages/go@latest
```

## Example

```go
package main

import kanti "github.com/kantiai/kanti-sdk/languages/go"

func main() {
	_ = kanti.WavToFile("Your coffee is ready.", "kanti.wav")
}
```

## Build from source and test

```sh
cd languages/go
CGO_ENABLED=1 go test ./...
CGO_ENABLED=0 go test ./...
```

## API

- `kanti.SampleRate` is `24000`; `kanti.DefaultSeed` is `0x5EED1234`.
- `kanti.Say(text)` / `kanti.SayWithSeed(text, seed)` returns `([]int16, error)`.
- `kanti.Stream(text, seed, onSamples)` delivers chunks of up to 192 samples; return `false` to abort early (`kanti.ErrAborted`).
- `kanti.Wav(text)` / `kanti.WavWithSeed(text, seed)` returns WAV `([]byte, error)`.
- `kanti.WavToFile(text, path)` writes a WAV file atomically.
- Empty or whitespace-only text returns `kanti.ErrEmptyText`.

## Licence

Apache-2.0. Keep `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` with every distribution.

## A voice of your own

Kanti AI also makes [custom voices for products](https://kantiai.com/for-products/).

## Licence

Apache-2.0 for the code and the voice. Keep [NOTICE](NOTICE) and [CMUDICT-LICENSE](CMUDICT-LICENSE) with it.
