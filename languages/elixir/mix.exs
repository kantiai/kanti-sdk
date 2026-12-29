defmodule KantiTts.MixProject do
  use Mix.Project

  def project do
    [
      app: :kanti_tts,
      version: "1.0.0",
      elixir: "~> 1.15",
      start_permanent: Mix.env() == :prod,
      description: "Kanti Tiny English text to speech in 254 KB, engine included (24 kHz mono).",
      package: package(),
      deps: []
    ]
  end

  def application do
    [extra_applications: [:logger]]
  end

  defp package do
    [
      licenses: ["Apache-2.0"],
      links: %{"Homepage" => "https://kantiai.com", "GitHub" => "https://github.com/kantiai/kanti-sdk"},
      files: ~w(lib c_src Makefile mix.exs README.md LICENSE NOTICE CMUDICT-LICENSE)
    ]
  end
end
