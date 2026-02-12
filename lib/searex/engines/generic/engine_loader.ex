defmodule Searex.Engines.Generic.EngineLoader do
  @moduledoc """
  Loads engines from YAML configuration.

  This module reads engine configurations from `priv/engines.yml` and builds
  `EngineRef` structs for each engine. Generic engines (json_engine, html_engine,
  xml_engine) have their modules generated at compile time by
  `Searex.Engines.Generated`. Custom engines reference their own Elixir modules.

  ## Usage

      # Load all engines from engines.yml
      refs = EngineLoader.load_engine_refs()
  """

  alias Searex.EngineRef

  @engines_path "priv/engines.yml"

  @doc """
  Loads all engines from engines.yml and returns a list of EngineRef structs.

  This is the primary entry point for the Registry to load all engines.
  """
  @spec load_engine_refs() :: [EngineRef.t()]
  def load_engine_refs do
    load_engine_refs(@engines_path)
  end

  @doc """
  Loads engine refs from a specific engines.yml file path.
  """
  @spec load_engine_refs(String.t()) :: [EngineRef.t()]
  def load_engine_refs(engines_path) do
    engines_path
    |> load_raw_engines()
    |> Enum.map(&build_engine_ref/1)
    |> Enum.reject(&is_nil/1)
  end

  @doc """
  Derives the dynamic module name for a generic engine.

  Used by both `Searex.Engines.Generated` (compile time) and this module (runtime)
  to ensure consistent naming.
  """
  @spec engine_module_name(String.t()) :: module()
  def engine_module_name(name) do
    module_suffix =
      name
      |> String.replace(~r/[^a-zA-Z0-9]/, "_")
      |> Macro.camelize()

    Module.concat([Searex, Engines, Dynamic, module_suffix])
  end

  # ============================================================
  # engines.yml loading
  # ============================================================

  defp load_raw_engines(engines_path) do
    case YamlElixir.read_from_file(engines_path) do
      {:ok, engines} when is_list(engines) ->
        Enum.map(engines, &normalize_engine_map/1)

      {:ok, _} ->
        []

      {:error, _reason} ->
        []
    end
  end

  defp normalize_engine_map(raw) when is_map(raw) do
    Map.new(raw, fn {k, v} -> {to_atom_key(k), v} end)
  end

  defp to_atom_key(key) when is_binary(key), do: String.to_atom(key)
  defp to_atom_key(key) when is_atom(key), do: key

  defp build_engine_ref(engine_map) do
    engine_type = to_string(engine_map[:engine_type] || "custom")

    case engine_type do
      type when type in ["json_engine", "html_engine", "xml_engine"] ->
        build_generic_ref(engine_map)

      "custom" ->
        build_custom_ref(engine_map)

      _ ->
        nil
    end
  end

  defp build_generic_ref(engine_map) do
    name = engine_map[:name]
    module_name = engine_module_name(name)

    if Code.ensure_loaded?(module_name) do
      engine_map
      |> Map.put(:module, module_name)
      |> Map.put(:engine_type, to_string(engine_map[:engine_type]))
      |> EngineRef.from_yaml()
    else
      nil
    end
  end

  defp build_custom_ref(engine_map) do
    module = resolve_custom_module(engine_map[:module])

    if module && Code.ensure_loaded?(module) do
      engine_map
      |> Map.put(:module, module)
      |> Map.put(:engine_type, "custom")
      |> EngineRef.from_yaml()
    else
      nil
    end
  end

  defp resolve_custom_module(nil), do: nil
  defp resolve_custom_module(module) when is_atom(module), do: module

  defp resolve_custom_module(module_string) when is_binary(module_string) do
    module_string =
      if String.starts_with?(module_string, "Elixir.") do
        module_string
      else
        "Elixir." <> module_string
      end

    String.to_atom(module_string)
  end
end
