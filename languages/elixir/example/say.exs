[text, out] =
  case System.argv() do
    [t, o | _] -> [t, o]
    [t] -> [t, "kanti.wav"]
    [] -> ["Your coffee is ready.", "kanti.wav"]
  end

:ok = KantiTts.wav_to_file(text, out)
IO.puts("Wrote #{out} (kanti #{KantiTts.version()}, #{KantiTts.sample_rate()} Hz)")
