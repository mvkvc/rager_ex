defmodule Rager.MixProject do
  use Mix.Project

  @version "0.1.0"

  def project do
    [
      app: :rager,
      version: @version,
      elixir: "~> 1.16",
      start_permanent: Mix.env() == :prod,
      dialyzer: dialyzer(),
      docs: docs(),
      deps: deps(),
      aliases: aliases(),
      test_pattern: "*_test.exs"
    ]
  end

  def application do
    [
      extra_applications: [:logger]
    ]
  end

  defp dialyzer do
    [
      plt_file: {:no_warn, "priv/plts/rager.plt"},
      plt_core_path: "priv/plts/core"
    ]
  end

  defp docs do
    [
      main: "readme",
      name: "Rager",
      source_ref: "v#{@version}",
      formatters: ["html"],
      extras: [
        {:"README.md", [title: "Overview"]},
        {:"LICENSE.md", [title: "License"]}
      ]
    ]
  end

  defp deps do
    [
      {:jason, "~> 1.4"},
      {:ecto, "~> 3.13"},
      {:bbmustache, "~> 1.12", optional: true},
      {:req, "~> 0.5", optional: true},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false},
      {:ex_doc, "~> 0.39", only: :dev, runtime: false}
    ]
  end

  defp aliases do
    [
      lint: [
        "format --check-formatted --no-exit",
        "credo --strict --mute-exit-status",
        "dialyzer --ignore-exit-status"
      ],
      precommit: [
        "compile --warnings-as-errors",
        "lint",
        "cmd env MIX_ENV=test mix test"
      ]
    ]
  end
end
