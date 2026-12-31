defmodule KantiTts.Native do
  @on_load :load_nif

  def load_nif do
    path =
      case System.get_env("KANTI_NIF_PATH") do
        nil -> default_path()
        p -> p
      end

    :erlang.load_nif(String.to_charlist(path), 0)
  end

  # In a release the compiled library is in the application's priv folder.
  defp default_path do
    case :code.priv_dir(:kanti_tts) do
      {:error, :bad_name} -> Path.expand("../priv/kanti_nif", __DIR__)
      dir -> Path.join(List.to_string(dir), "kanti_nif")
    end
  end

  def version, do: :erlang.nif_error(:nif_not_loaded)
  def say_pcm(_text, _seed), do: :erlang.nif_error(:nif_not_loaded)
  def wav(_text, _seed), do: :erlang.nif_error(:nif_not_loaded)
  def stream_to(_text, _seed, _pid, _ref), do: :erlang.nif_error(:nif_not_loaded)
end

defmodule KantiTts do
  @sample_rate 24_000
  @default_seed 0x5EED1234

  def sample_rate, do: @sample_rate
  def default_seed, do: @default_seed
  def version, do: KantiTts.Native.version()

  def say_pcm(text, opts \\ []) when is_binary(text) do
    seed = Keyword.get(opts, :seed, @default_seed)
    if String.trim(text) == "", do: {:error, :empty_text}, else: KantiTts.Native.say_pcm(text, seed)
  end

  def say(text, opts \\ []) when is_binary(text) do
    with {:ok, bin} <- say_pcm(text, opts) do
      {:ok, for(<<s::little-signed-16 <- bin>>, do: s)}
    end
  end

  def wav(text, opts \\ []) when is_binary(text) do
    seed = Keyword.get(opts, :seed, @default_seed)
    if String.trim(text) == "", do: {:error, :empty_text}, else: KantiTts.Native.wav(text, seed)
  end

  def wav_to_file(text, path, opts \\ []) when is_binary(text) and is_binary(path) do
    with {:ok, bytes} <- wav(text, opts) do
      part = path <> ".part"
      :ok = File.write(part, bytes)
      File.rename(part, path)
    end
  end

  def stream(text, on_samples, opts \\ []) when is_binary(text) and is_function(on_samples, 1) do
    seed = Keyword.get(opts, :seed, @default_seed)

    if String.trim(text) == "" do
      {:error, :empty_text}
    else
      ref = make_ref()
      parent = self()

      task =
        Task.async(fn ->
          res = KantiTts.Native.stream_to(text, seed, parent, ref)
          send(parent, {:kanti_done, ref, res})
          res
        end)

      result = receive_chunks(ref, on_samples)
      Task.await(task, :infinity)
      result
    end
  end

  defp receive_chunks(ref, on_samples) do
    receive do
      {:kanti_chunk, ^ref, chunk} ->
        on_samples.(chunk)
        receive_chunks(ref, on_samples)

      {:kanti_done, ^ref, res} ->
        res
    end
  end
end
