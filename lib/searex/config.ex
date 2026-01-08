defmodule Searex.EngineConfig do
  @moduledoc """
  Runtime configuration for search engines.

  Provides a unified way to configure engine-specific settings like
  API keys, base URLs, and timeouts.

  ## Configuration

  In your config files:

      config :searex, :engines,
        github: [
          api_key: "ghp_xxx",
          timeout: 30_000
        ],
        deepl: [
          api_key: {:system, "DEEPL_API_KEY"},
          base_url: "https://api.deepl.com/v2"
        ],
        opensemantic: [
          base_url: "http://localhost:8983/solr"
        ]

  ## Environment Variables

  API keys can reference environment variables:

      api_key: {:system, "GITHUB_TOKEN"}

  Or use direct values:

      api_key: "your-api-key"
  """

  @default_timeout 15_000

  def get(engine, key, default \\ nil) do
    engine_config = :searex |> Application.get_env(:engines, %{}) |> Map.new()
    engine_settings = Map.get(engine_config, engine, [])

    case Keyword.get(engine_settings, key, default) do
      {:system, env_var} -> System.get_env(env_var)
      value -> value
    end
  end

  def api_key(engine) do
    get(engine, :api_key) || get_env_key(engine)
  end

  def base_url(engine, default) do
    get(engine, :base_url, default)
  end

  def timeout(engine) do
    get(engine, :timeout, @default_timeout)
  end

  defp get_env_key(engine) do
    env_var = engine |> Atom.to_string() |> String.upcase() |> Kernel.<>("_API_KEY")
    System.get_env(env_var)
  end
end
