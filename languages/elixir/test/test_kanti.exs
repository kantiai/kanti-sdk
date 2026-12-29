import Bitwise

defmodule KantiTest do
  def fnv1a(bin, sum \\ 2_166_136_261) do
    do_fnv1a(bin, sum)
  end

  defp do_fnv1a(<<b::8, rest::binary>>, sum) do
    next = (bxor(sum, b) * 16_777_619) &&& 0xFFFFFFFF
    do_fnv1a(rest, next)
  end

  defp do_fnv1a(<<>>, sum), do: sum

  def run(sent_path, exp_path) do
    true = KantiTts.sample_rate() == 24_000
    true = KantiTts.default_seed() == 0x5EED1234
    {:error, :empty_text} = KantiTts.say_pcm("   \t\n")

    sentences = sent_path |> File.read!() |> String.split(~r/\r?\n/, trim: true)
    expected = exp_path |> File.read!() |> String.split(~r/\r?\n/, trim: true)
    50 = length(sentences)
    50 = length(expected)

    Enum.zip(sentences, expected)
    |> Enum.each(fn {line, eline} ->
      [idx_s, n_s, h_s] = String.split(eline)
      idx = String.to_integer(idx_s)
      exp_n = String.to_integer(n_s)
      exp_h = String.to_integer(h_s)

      {:ok, pcm} = KantiTts.say_pcm(line)
      unless byte_size(pcm) == exp_n * 2 and fnv1a(pcm) == exp_h do
        raise "say_pcm mismatch line #{idx}"
      end

      {:ok, agent} = Agent.start_link(fn -> 2_166_136_261 end)
      {:ok, sn} =
        KantiTts.stream(line, fn chunk ->
          Agent.update(agent, &fnv1a(chunk, &1))
        end)
      sh = Agent.get(agent, & &1)
      Agent.stop(agent)
      unless sn == exp_n and sh == exp_h do
        raise "stream mismatch line #{idx}"
      end

      {:ok, w} = KantiTts.wav(line)
      <<"RIFF", _::binary-size(40), body::binary>> = w
      unless byte_size(w) == 44 + exp_n * 2 and fnv1a(body) == exp_h do
        raise "wav mismatch line #{idx}"
      end
    end)

    # Concurrent Task execution across dirty CPU schedulers
    t1 = Task.async(fn -> {:ok, p} = KantiTts.say_pcm(Enum.at(sentences, 0)); fnv1a(p) end)
    t2 = Task.async(fn -> {:ok, p} = KantiTts.say_pcm(Enum.at(sentences, 1)); fnv1a(p) end)
    [_, _, h1] = String.split(Enum.at(expected, 0))
    [_, _, h2] = String.split(Enum.at(expected, 1))
    true = Task.await(t1) == String.to_integer(h1)
    true = Task.await(t2) == String.to_integer(h2)

    IO.puts("kanti-elixir: 50 of 50 sentences match sample for sample (libkanti #{KantiTts.version()})")
  end
end

[sent_path, exp_path] =
  case System.argv() do
    [s, e | _] -> [s, e]
    _ -> ["../test/sentences.txt", "../test/expected.txt"]
  end

KantiTest.run(sent_path, exp_path)
