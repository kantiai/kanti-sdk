defmodule KantiTts.MixProject do
  use Mix.Project

  def project do
    [
      app: :kanti_tts,
      version: "1.1.0",
      elixir: "~> 1.15",
      start_permanent: Mix.env() == :prod,
      compilers: [:elixir_make] ++ Mix.compilers(),
      make_targets: ["all"],
      make_clean: ["clean"],
      name: "Kanti TTS",
      source_url: "https://github.com/kantiai/kanti-sdk",
      docs: [main: "readme", extras: ["README.md"]],
      description: "A small English voice that speaks offline: text to speech in 251 KB, engine and voice included.",
      package: package(),
      deps: [{:elixir_make, "~> 0.9", runtime: false}, {:ex_doc, "~> 0.38", only: :dev, runtime: false}]
    ]
  end

  def application do
    [extra_applications: [:logger]]
  end

  defp package do
    [
      licenses: ["Apache-2.0"],
      links: %{"Hear it" => "https://kantiai.com/?utm_source=hex&utm_medium=listing", "GitHub" => "https://github.com/kantiai/kanti-sdk"},
      files: ~w(lib c_src Makefile mix.exs README.md LICENSE NOTICE CMUDICT-LICENSE)
    ]
  end
end
