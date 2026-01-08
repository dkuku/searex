defmodule Searex.MixProject do
  use Mix.Project

  def project do
    [
      app: :searex,
      version: "0.1.0",
      elixir: "~> 1.17",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      elixirc_paths: elixirc_paths(Mix.env()),
      test_coverage: [summary: [threshold: 50]]
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      extra_applications: [:logger]
    ]
  end

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
      {:jsonpath_to_access, "~> 0.1"},
      {:yaml_elixir, "~> 2.0"},
      {:sweet_xml, "~> 0.7"},
      {:floki, "~> 0.37"},
      {:lazy_html, "~> 0.1"},
      {:req, "~> 0.5"},
      {:brotli, "~> 0.3"},
      {:ezstd, "~> 1.0"},
      {:jason, "~> 1.4"},
      {:plug, "~> 1.0"},
      {:finch, "~> 0.18"},
      {:flow, "~> 1.2"},
      {:igniter, "~> 0.6", only: [:dev, :test]},
      {:mimic, "~> 2.2", only: :test},
      {:dialyxir, "~> 1.0", only: :dev, runtime: false},
      {:sourceror, "~> 1.10", only: [:dev, :test]},
      {:assert_value, "~> 0.10", only: :test},
      {:ex_doc, "~> 0.35", only: :dev, runtime: false},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:styler, "~> 1.0", only: :dev, runtime: false},
      {:benchee, "~> 1.3", only: :dev, runtime: false}
    ]
  end

  # Specifies which paths to compile per environment
  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]
end
