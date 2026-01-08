defmodule Searex.Engines.Generic.EngineLoader do
  @moduledoc """
  Loads and manages generic engines from YAML configuration.

  This module reads engine configurations from the settings.yml file
  and creates runtime engine instances that can be used for searching.

  ## Usage

      # Load all generic engines from settings
      engines = EngineLoader.load_engines()

      # Get a specific engine by name
      {:ok, engine} = EngineLoader.get_engine("mdn")

      # Search using a generic engine
      {:ok, response} = engine.request("javascript")
      results = engine.response(response.body)

  ## Supported Engine Types

  - `json_engine` - For APIs returning JSON
  - `xpath` - For websites returning HTML
  - `xml_engine` - For APIs returning XML/Atom feeds
  """

  alias Searex.Engines.Generic.HtmlEngine
  alias Searex.Engines.Generic.JsonEngine
  alias Searex.Engines.Generic.XmlEngine

  @settings_path "priv/settings.yml"

  @doc """
  Loads all generic engines from the settings file.

  Returns a map of engine name to engine configuration.
  """
  @spec load_engines() :: %{String.t() => map()}
  def load_engines do
    load_engines(@settings_path)
  end

  @doc """
  Loads generic engines from a specific settings file path.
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
  Gets a specific engine by name.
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
  Lists all available generic engine names.
  """
  @spec list_engine_names() :: list(String.t())
  def list_engine_names do
    load_engines() |> Map.keys() |> Enum.sort()
  end

  @doc """
  Performs a search using a generic engine.
  """
  @spec search(String.t(), String.t(), map()) :: {:ok, list(map())} | {:error, any()}
  def search(engine_name, query, params \\ %{}) do
    with {:ok, engine} <- get_engine(engine_name),
         {:ok, response} <- do_request(engine, query, params) do
      results = do_response(engine, response.body)
      {:ok, results}
    end
  end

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

  @doc """
  Creates all dynamic engine modules from settings.

  This is useful for registering all generic engines at application startup.
  """
  @spec create_all_engine_modules() :: list({:ok, module()} | {:error, any()})
  def create_all_engine_modules do
    load_engines()
    |> Map.values()
    |> Enum.map(&create_engine_module/1)
  end
end
