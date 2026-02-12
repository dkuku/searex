defmodule Searex.EngineRef do
  @moduledoc """
  A unified reference to any search engine, whether static (compiled module)
  or dynamic (loaded from engines.yml).

  This provides a consistent interface for working with engines regardless
  of their origin, enabling the search system to treat all engines uniformly.

  ## Fields

  - `name` - Unique engine identifier (e.g., "github", "fdroid", "mdn")
  - `module` - The engine module (static or dynamically created)
  - `source` - `:static` for compiled modules, `:dynamic` for engines.yml engines
  - `engine_type` - Engine type: "json_engine", "html_engine", "xml_engine", "custom"
  - `categories` - List of categories (e.g., ["general", "it"])
  - `tags` - List of tags for filtering
  - `shortcut` - Optional bang shortcut (e.g., "gh" for GitHub)
  - `disabled` - Whether the engine is disabled
  - `timeout` - Request timeout in seconds
  - `about` - Engine metadata (from YAML)
  - `config` - Engine configuration (from YAML)

  ## Example

      %EngineRef{
        name: "github",
        module: Searex.Engines.GitHub,
        source: :dynamic,
        engine_type: "custom",
        categories: ["it", "repos"],
        tags: ["code", "git", "repos"],
        shortcut: "gh",
        disabled: false,
        timeout: 3.0
      }
  """

  @type t :: %__MODULE__{
          name: String.t(),
          module: module(),
          source: :static | :dynamic,
          engine_type: String.t(),
          categories: [String.t()],
          tags: [String.t()],
          shortcut: String.t() | nil,
          disabled: boolean(),
          timeout: float(),
          about: Searex.About.t() | nil,
          config: Searex.Config.t() | nil
        }

  defstruct [
    :name,
    :module,
    :source,
    engine_type: "custom",
    categories: [],
    tags: [],
    shortcut: nil,
    disabled: false,
    timeout: 3.0,
    about: nil,
    config: nil
  ]

  @doc """
  Creates an EngineRef from a static engine module.

  This is used for backwards compatibility during the migration period.
  Prefer `from_yaml/1` for YAML-configured engines.
  """
  @spec from_module(module()) :: t()
  def from_module(module) when is_atom(module) do
    config = module.config()
    about_info = module.about()

    %__MODULE__{
      name: module_to_name(module),
      module: module,
      source: :static,
      engine_type: "custom",
      categories: normalize_list(config.categories),
      tags: normalize_list(module.tags()),
      shortcut: nil,
      disabled: about_info.status != :working,
      timeout: 3.0,
      about: about_info,
      config: config
    }
  end

  @doc """
  Creates an EngineRef from a YAML engine configuration map.

  This is the primary constructor for engines loaded from `priv/engines.yml`.
  """
  @spec from_yaml(map()) :: t()
  def from_yaml(engine_map) do
    about_data = engine_map[:about] || %{}

    %__MODULE__{
      name: engine_map[:name],
      module: engine_map[:module],
      source: :dynamic,
      engine_type: to_string(engine_map[:engine_type] || "custom"),
      categories: normalize_list(engine_map[:categories]),
      tags: normalize_list(engine_map[:tags]),
      shortcut: engine_map[:shortcut],
      disabled: engine_map[:disabled] || false,
      timeout: engine_map[:timeout] || 3.0,
      about: build_about(about_data),
      config: build_config(engine_map)
    }
  end

  @doc """
  Creates an EngineRef from a dynamic engine configuration.

  Legacy constructor for engines loaded from settings.yml.
  """
  @spec from_dynamic(map()) :: t()
  def from_dynamic(%{name: name, module: module, config: config}) do
    %__MODULE__{
      name: name,
      module: module,
      source: :dynamic,
      engine_type: infer_engine_type(module),
      categories: Map.get(config, :categories, []),
      tags: Map.get(config, :tags, []),
      shortcut: Map.get(config, :shortcut),
      disabled: Map.get(config, :disabled, false),
      timeout: Map.get(config, :timeout, 3.0)
    }
  end

  @doc """
  Executes a search request on this engine.
  """
  @spec request(t(), String.t(), map()) :: {:ok, map()} | {:error, any()}
  def request(%__MODULE__{module: module}, query, params \\ %{}) do
    module.request(query, params)
  end

  @doc """
  Parses the response body from this engine.
  """
  @spec response(t(), any()) :: [map()]
  def response(%__MODULE__{module: module}, body) do
    module.response(body)
  end

  @doc """
  Returns the engine's about information.

  Reads from the stored YAML-sourced about data when available,
  falls back to module callback for static engines.
  """
  @spec about(t()) :: Searex.About.t()
  def about(%__MODULE__{about: %Searex.About{} = about}), do: about

  def about(%__MODULE__{module: module}) do
    if function_exported?(module, :about, 0) do
      module.about()
    else
      %Searex.About{}
    end
  end

  @doc """
  Returns the engine's configuration.

  Reads from the stored YAML-sourced config data when available,
  falls back to module callback for static engines.
  """
  @spec config(t()) :: Searex.Config.t()
  def config(%__MODULE__{config: %Searex.Config{} = config}), do: config

  def config(%__MODULE__{module: module}) do
    if function_exported?(module, :config, 0) do
      module.config()
    else
      %Searex.Config{}
    end
  end

  @doc """
  Checks if the engine matches the given category.
  """
  @spec in_category?(t(), String.t()) :: boolean()
  def in_category?(%__MODULE__{categories: categories}, category) do
    category in categories
  end

  @doc """
  Checks if the engine has any of the given tags.
  """
  @spec has_tag?(t(), String.t() | [String.t()]) :: boolean()
  def has_tag?(%__MODULE__{tags: tags}, tag) when is_binary(tag) do
    tag in tags
  end

  def has_tag?(%__MODULE__{tags: engine_tags}, tags) when is_list(tags) do
    Enum.any?(tags, &(&1 in engine_tags))
  end

  # Private helpers

  defp normalize_list(nil), do: []
  defp normalize_list(list) when is_list(list), do: list
  defp normalize_list(str) when is_binary(str), do: [str]

  defp module_to_name(module) do
    module
    |> Module.split()
    |> List.last()
    |> Macro.underscore()
  end

  defp build_about(about_data) when is_map(about_data) do
    %Searex.About{
      website: about_data[:website] || about_data["website"],
      wikidata_id: about_data[:wikidata_id] || about_data["wikidata_id"],
      official_api_documentation:
        about_data[:official_api_documentation] || about_data["official_api_documentation"],
      use_official_api: about_data[:use_official_api] || about_data["use_official_api"] || false,
      require_api_key: about_data[:require_api_key] || about_data["require_api_key"] || false,
      results: about_data[:results] || about_data["results"] || "HTML"
    }
  end

  defp build_about(_), do: %Searex.About{}

  defp build_config(engine_map) do
    %Searex.Config{
      paging: engine_map[:paging] || false,
      time_range_support: engine_map[:time_range_support] || false,
      categories: normalize_list(engine_map[:categories]),
      results_per_page: engine_map[:results_per_page],
      max_page: engine_map[:max_page],
      safesearch: engine_map[:safesearch],
      language_support: engine_map[:language_support]
    }
  end

  defp infer_engine_type(module) do
    case module do
      Searex.Engines.Generic.JsonEngine -> "json_engine"
      Searex.Engines.Generic.HtmlEngine -> "html_engine"
      Searex.Engines.Generic.XmlEngine -> "xml_engine"
      Searex.Engines.Generic.XpathEngine -> "html_engine"
      _ -> "custom"
    end
  end
end
