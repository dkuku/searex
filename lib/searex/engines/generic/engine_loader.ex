defmodule Searex.Engines.Generic.EngineLoader do
  @moduledoc """
  Loads and manages engines from YAML configuration.

  This module reads engine configurations from `priv/engines.yml` and creates
  runtime engine instances. It supports four engine types:

  - `json_engine` - For APIs returning JSON
  - `html_engine` - For websites returning HTML (CSS selector-based)
  - `xml_engine` - For APIs returning XML/Atom feeds
  - `custom` - For engines with complex logic that need Elixir modules

  ## Usage

      # Load all engines from engines.yml
      engines = EngineLoader.load_engines()

      # Create EngineRef structs for all engines
      refs = EngineLoader.load_engine_refs()
  """

  alias Searex.EngineRef
  alias Searex.Engines.Generic.HtmlEngine
  alias Searex.Engines.Generic.JsonEngine
  alias Searex.Engines.Generic.XmlEngine

  @engines_path "priv/engines.yml"
  @settings_path "priv/settings.yml"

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
  Loads all generic engines from the settings file (legacy support).

  Returns a map of engine name to engine configuration.
  """
  @spec load_engines() :: %{String.t() => map()}
  def load_engines do
    load_engines(@settings_path)
  end

  @doc """
  Loads generic engines from a specific settings file path (legacy support).
  """
  @spec load_engines(String.t()) :: %{String.t() => map()}
  def load_engines(settings_path) do
    case YamlElixir.read_from_file(settings_path) do
      {:ok, settings} ->
        settings
        |> Map.get("engines", [])
        |> Enum.filter(&is_generic_engine?/1)
        |> Enum.map(&build_engine/1)
        |> Enum.reject(&is_nil/1)
        |> Map.new(fn engine -> {engine.name, engine} end)

      {:error, _reason} ->
        %{}
    end
  end

  @doc """
  Gets a specific engine by name (legacy support).
  """
  @spec get_engine(String.t()) :: {:ok, map()} | {:error, :not_found}
  def get_engine(name) do
    engines = load_engines()

    case Map.get(engines, name) do
      nil -> {:error, :not_found}
      engine -> {:ok, engine}
    end
  end

  @doc """
  Lists all available generic engine names (legacy support).
  """
  @spec list_engine_names() :: list(String.t())
  def list_engine_names do
    load_engines() |> Map.keys() |> Enum.sort()
  end

  @doc """
  Performs a search using a generic engine (legacy support).
  """
  @spec search(String.t(), String.t(), map()) :: {:ok, list(map())} | {:error, any()}
  def search(engine_name, query, params \\ %{}) do
    with {:ok, engine} <- get_engine(engine_name),
         {:ok, response} <- do_request(engine, query, params) do
      results = do_response(engine, response.body)
      {:ok, results}
    end
  end

  @doc """
  Creates a dynamic module for a generic engine.

  This allows the engine to be used like a regular Searex engine module,
  implementing the `Searex.Engine` behaviour.
  """
  @spec create_engine_module(map()) :: {:ok, module()} | {:error, any()}
  def create_engine_module(engine) do
    module_name = engine_module_name(engine.name)

    if Code.ensure_loaded?(module_name) do
      {:ok, module_name}
    else
      create_module(module_name, engine)
    end
  end

  @doc """
  Creates all dynamic engine modules from settings (legacy support).
  """
  @spec create_all_engine_modules() :: list({:ok, module()} | {:error, any()})
  def create_all_engine_modules do
    load_engines()
    |> Map.values()
    |> Enum.map(&create_engine_module/1)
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
      "json_engine" -> build_generic_ref(engine_map, JsonEngine, :json)
      "html_engine" -> build_generic_ref(engine_map, HtmlEngine, :html)
      "xml_engine" -> build_generic_ref(engine_map, XmlEngine, :xml)
      "custom" -> build_custom_ref(engine_map)
      _ -> nil
    end
  end

  defp build_generic_ref(engine_map, generic_module, type) do
    name = engine_map[:name]
    config = generic_module.new(engine_map)

    # Create dynamic module for this engine
    engine = %{
      type: type,
      name: name,
      config: config,
      module: generic_module
    }

    case create_engine_module(engine) do
      {:ok, module} ->
        engine_map
        |> Map.put(:module, module)
        |> Map.put(:engine_type, to_string(engine_map[:engine_type]))
        |> EngineRef.from_yaml()

      {:error, _} ->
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
    # Support both "Searex.Engines.GitHub" and "Elixir.Searex.Engines.GitHub"
    module_string =
      if String.starts_with?(module_string, "Elixir.") do
        module_string
      else
        "Elixir." <> module_string
      end

    String.to_atom(module_string)
  end

  # ============================================================
  # Legacy settings.yml support
  # ============================================================

  defp is_generic_engine?(config) do
    engine_type = config["engine"]
    engine_type in ["json_engine", "xpath", "html_engine", "xml_engine"]
  end

  defp build_engine(config) do
    engine_type = config["engine"]
    name = config["name"]

    case engine_type do
      "json_engine" ->
        %{
          type: :json,
          name: name,
          config: JsonEngine.new(normalize_config(config)),
          module: JsonEngine
        }

      "xpath" ->
        %{
          type: :html,
          name: name,
          config: HtmlEngine.new(normalize_config(config)),
          module: HtmlEngine
        }

      "html_engine" ->
        %{
          type: :html,
          name: name,
          config: HtmlEngine.new(normalize_config(config)),
          module: HtmlEngine
        }

      "xml_engine" ->
        %{
          type: :xml,
          name: name,
          config: XmlEngine.new(normalize_config(config)),
          module: XmlEngine
        }

      _ ->
        nil
    end
  end

  defp normalize_config(config) do
    Map.new(config, fn {k, v} -> {String.to_atom(k), v} end)
  end

  defp do_request(engine, query, params) do
    engine.module.request(engine.config, query, params)
  end

  defp do_response(engine, body) do
    engine.module.response(engine.config, body)
  end

  defp engine_module_name(name) do
    module_suffix =
      name
      |> String.replace(~r/[^a-zA-Z0-9]/, "_")
      |> Macro.camelize()

    Module.concat([Searex, Engines, Dynamic, module_suffix])
  end

  defp create_module(module_name, engine) do
    engine_config = engine.config
    engine_module = engine.module
    engine_name = engine.name

    contents =
      quote do
        @behaviour Searex.Engine

        @engine_config unquote(Macro.escape(engine_config))
        @engine_module unquote(engine_module)
        @engine_name unquote(engine_name)

        @impl true
        def tags do
          categories = @engine_config[:categories] || []
          if is_list(categories), do: categories, else: [categories]
        end

        @impl true
        def about do
          %Searex.About{
            website: @engine_config[:search_url] |> URI.parse() |> Map.get(:host),
            wikidata_id: nil,
            official_api_documentation: nil,
            use_official_api: false,
            require_api_key: false,
            results: engine_type_to_results(@engine_module)
          }
        end

        @impl true
        def config do
          %Searex.Config{
            paging: @engine_config[:paging] || false,
            time_range_support: false,
            categories: tags(),
            results_per_page: @engine_config[:page_size] || 10,
            safesearch: false,
            language_support: false,
            max_page: 10
          }
        end

        @impl true
        def request(query, params \\ %{}) do
          @engine_module.request(@engine_config, query, params)
        end

        @impl true
        def response(body) do
          @engine_module.response(@engine_config, body)
        end

        defp engine_type_to_results(module) do
          case module do
            Searex.Engines.Generic.JsonEngine -> "JSON"
            Searex.Engines.Generic.HtmlEngine -> "HTML"
            Searex.Engines.Generic.XpathEngine -> "HTML"
            Searex.Engines.Generic.XmlEngine -> "XML"
            _ -> "Unknown"
          end
        end
      end

    try do
      Module.create(module_name, contents, Macro.Env.location(__ENV__))
      {:ok, module_name}
    rescue
      e -> {:error, e}
    end
  end
end
