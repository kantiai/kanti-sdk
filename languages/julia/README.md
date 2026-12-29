# kanti-tts for Julia (`KantiTts.jl`)

`KantiTts.jl` calls `libkanti` through Julia's `ccall`. The library holds the engine and the voice in 254 KB.

## Install

Build `libkanti` in a clone and point Julia at the package folder. The package finds the library it was built beside.

```sh
git clone https://github.com/kantiai/kanti-sdk
make -C kanti-sdk/languages/c
julia -e 'using Pkg; Pkg.develop(path="kanti-sdk/languages/julia")'
```

## Example

```julia
using KantiTts

wav_to_file("Your coffee is ready.", "kanti.wav")
```

## Build from source and test

```sh
make -C languages/c
julia languages/julia/test/runtests.jl languages/c/build/libkanti.dylib languages/test/sentences.txt languages/test/expected.txt
```

## Licence

Apache-2.0. Keep `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` with every distribution.
