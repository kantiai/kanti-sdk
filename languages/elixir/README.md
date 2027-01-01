# Kanti TTS for Elixir

**A small English voice that speaks offline, 251 KB.** Text to speech (TTS) for Elixir and Phoenix, with the engine and the voice compiled into your release. No API key, no server and no model to download.

[![Type a sentence and hear it made in your browser](https://raw.githubusercontent.com/kantiai/kanti-tts/main/assets/card.png)](https://kantiai.com/?utm_source=hex&utm_medium=listing)

[Hear it at kantiai.com](https://kantiai.com/?utm_source=hex&utm_medium=listing) · [All toolkits](https://github.com/kantiai/kanti-sdk) · [A voice of your own](https://kantiai.com/for-products/)

## Install

```elixir
def deps do
  [{:kanti_tts, github: "kantiai/kanti-tts-elixir", tag: "v1.0.1"}]
end
```

Mix builds the C code, so it needs `make` and a C compiler. The voice works on the dirty CPU schedulers, so your other processes stay quick.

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
