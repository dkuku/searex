defmodule Searex.Engines.Generated do
  @moduledoc """
  Compile-time generated engine modules from engines.yml.

  This module reads `priv/engines.yml` at compile time and generates
  `Searex.Engines.Dynamic.*` modules for all generic engines (json_engine,
  html_engine, xml_engine). The generated modules implement the `Searex.Engine`
  behaviour and delegate to the appropriate generic engine module.

  This replaces runtime `Module.create/3` with compile-time generation,
  giving us compile-time checks, dialyzer support, and faster startup.
  """

  @external_resource "priv/engines.yml"

  alias Searex.Engines.Generic.HtmlEngine
  alias Searex.Engines.Generic.JsonEngine
  alias Searex.Engines.Generic.XmlEngine

  {:ok, engines} = YamlElixir.read_from_file("priv/engines.yml")

  generic_engines =
    engines
    |> Enum.filter(fn e -> e["engine_type"] in ["json_engine", "html_engine", "xml_engine"] end)

  for engine_config <- generic_engines do
    module_suffix =
      engine_config["name"]
      |> String.replace(~r/[^a-zA-Z0-9]/, "_")
      |> Macro.camelize()

    module_name = Module.concat([Searex, Engines, Dynamic, module_suffix])

    generic_module =
      case engine_config["engine_type"] do
        "json_engine" -> JsonEngine
        "html_engine" -> HtmlEngine
        "xml_engine" -> XmlEngine
      end

    config_map = Map.new(engine_config, fn {k, v} -> {String.to_atom(k), v} end)
    engine_cfg = generic_module.new(config_map)
    engine_name = engine_config["name"]

    results_label =
      case engine_config["engine_type"] do
        "json_engine" -> "JSON"
        "html_engine" -> "HTML"
        "xml_engine" -> "XML"
      end

    contents =
      quote do
        @behaviour Searex.Engine

        @engine_config unquote(Macro.escape(engine_cfg))
        @engine_module unquote(generic_module)
        @engine_name unquote(engine_name)
        @results_label unquote(results_label)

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
            results: @results_label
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
      end

    Module.create(module_name, contents, Macro.Env.location(__ENV__))
  end
end
