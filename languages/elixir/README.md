# kanti-tts for Elixir

`KantiTts` is a NIF that compiles the Kanti Tiny C99 engine and voice (254 KB) into your release. Synthesis runs on the BEAM's dirty CPU schedulers, so the normal schedulers stay responsive.

## Install

Clone the repository next to your project and build the NIF:

```sh
git clone https://github.com/kantiai/kanti-sdk ../kanti-sdk
make -C ../kanti-sdk/languages/elixir
```

Then add it to `mix.exs` as a path dependency:

```elixir
def deps do
  [{:kanti_tts, path: "../kanti-sdk/languages/elixir"}]
end
```

## Example

```elixir
:ok = KantiTts.wav_to_file("Your coffee is ready.", "kanti.wav")
```

## Build from source and test

```sh
make -C languages/elixir test
```

## Licence

Apache-2.0. Keep `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` with every distribution.
