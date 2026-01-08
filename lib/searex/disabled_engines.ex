defmodule Searex.DisabledEngines do
  @moduledoc """
  Manages the list of disabled engines loaded from configuration.

  Engines can be disabled for various reasons:
  - `requires_api_key` - Engine needs API key configuration
  - `requires_instance` - Engine needs a self-hosted instance URL
  - `bot_protection` - Site blocks automated requests
  - `geo_restricted` - API only works from certain regions
  - `domain_unreachable` - Site is down or domain changed
  - `api_changed` - API format changed, needs update
  - `javascript_required` - Site requires JavaScript rendering

  ## Configuration

  Disabled engines are configured in `priv/disabled_engines.yml`:

      disabled_engines:
        - name: spotify
          reason: requires_api_key
        - name: google
          reason: bot_protection

  ## Usage

      # Load at application startup
      Searex.DisabledEngines.load()

      # Check if engine is disabled
      Searex.DisabledEngines.disabled?("spotify")
      #=> true

      # Get reason for disabling
      Searex.DisabledEngines.reason("spotify")
      #=> "requires_api_key"

      # List all disabled engines
      Searex.DisabledEngines.all()
      #=> [%{name: "spotify", reason: "requires_api_key"}, ...]
  """

  @config_file "disabled_engines.yml"

  @doc """
  Loads disabled engines from the configuration file.

  Call this at application startup:

      Searex.DisabledEngines.load()

  Returns `{:ok, count}` where count is the number of disabled engines loaded.
  """
  @spec load() :: {:ok, non_neg_integer()}
  def load do
    config_path = Path.join(:code.priv_dir(:searex), @config_file)

    disabled =
      if File.exists?(config_path) do
        config_path
        |> YamlElixir.read_from_file!()
        |> Map.get("disabled_engines", [])
        |> Enum.map(&normalize_entry/1)
      else
        []
      end

    :persistent_term.put(:searex_disabled_engines, disabled)
    {:ok, length(disabled)}
  end

  @doc """
  Checks if an engine is disabled.
  """
  @spec disabled?(String.t()) :: boolean()
  def disabled?(engine_name) when is_binary(engine_name) do
    all()
    |> Enum.any?(&(&1.name == engine_name))
  end

  @doc """
  Gets the reason an engine is disabled, or nil if not disabled.
  """
  @spec reason(String.t()) :: String.t() | nil
  def reason(engine_name) when is_binary(engine_name) do
    case Enum.find(all(), &(&1.name == engine_name)) do
      nil -> nil
      entry -> entry.reason
    end
  end

  @doc """
  Returns all disabled engines.
  """
  @spec all() :: [%{name: String.t(), reason: String.t()}]
  def all do
    :persistent_term.get(:searex_disabled_engines, [])
  end

  @doc """
  Returns list of disabled engine names.
  """
  @spec names() :: [String.t()]
  def names do
    all() |> Enum.map(& &1.name)
  end

  @doc """
  Enables an engine at runtime (removes from disabled list).
  """
  @spec enable(String.t()) :: :ok
  def enable(engine_name) when is_binary(engine_name) do
    updated = Enum.reject(all(), &(&1.name == engine_name))
    :persistent_term.put(:searex_disabled_engines, updated)
    :ok
  end

  @doc """
  Disables an engine at runtime.
  """
  @spec disable(String.t(), String.t()) :: :ok
  def disable(engine_name, reason \\ "runtime_disabled") when is_binary(engine_name) do
    unless disabled?(engine_name) do
      updated = [%{name: engine_name, reason: reason} | all()]
      :persistent_term.put(:searex_disabled_engines, updated)
    end

    :ok
  end

  defp normalize_entry(%{"name" => name, "reason" => reason}) do
    %{name: name, reason: reason}
  end

  defp normalize_entry(%{"name" => name}) do
    %{name: name, reason: "unspecified"}
  end
end
