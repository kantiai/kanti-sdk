# kanti-tts for OCaml

The `Kanti` module binds `libkanti` through C stubs. It releases the OCaml runtime lock while it speaks, so other domains and threads keep running.

## Install

Build the library and the module in a clone, and link both into your program:

```sh
git clone https://github.com/kantiai/kanti-sdk
make -C kanti-sdk/languages/c
make -C kanti-sdk/languages/ocaml
K=kanti-sdk/languages
ocamlc -custom -I $K/ocaml/build $K/ocaml/build/kanti.cmo hello.ml \
  $K/ocaml/build/kanti_stubs.o $K/c/build/libkanti.a -cclib -lm -cclib -lpthread -o hello
```

## Example

```ocaml
let () = Kanti.wav_to_file "Your coffee is ready." "kanti.wav"
```

## Build from source and test

```sh
make -C languages/c
make -C languages/ocaml test
```

## Licence

Apache-2.0. Keep `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` with every distribution.
