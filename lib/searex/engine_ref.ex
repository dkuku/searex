defmodule Searex.EngineRef do
  @moduledoc """
  A unified reference to any search engine, whether static (compiled module)
  or dynamic (loaded from settings.yml).

  This provides a consistent interface for working with engines regardless
  of their origin, enabling the search system to treat all engines uniformly.

  ## Fields

  - `name` - Unique engine identifier (e.g., "github", "fdroid", "mdn")
  - `module` - The engine module (static or dynamically created)
  - `source` - `:static` for compiled modules, `:dynamic` for settings.yml engines
  - `categories` - List of categories (e.g., ["general", "it"])
  - `tags` - List of tags for filtering
  - `shortcut` - Optional bang shortcut (e.g., "gh" for GitHub)
  - `disabled` - Whether the engine is disabled
  - `timeout` - Request timeout in seconds

  ## Example

      %EngineRef{
        name: "github",
        module: Searex.Engines.GitHub,
        source: :static,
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
          categories: [String.t()],
          tags: [String.t()],
          shortcut: String.t() | nil,
          disabled: boolean(),
          timeout: float()
        }

  defstruct [
    :name,
    :module,
    :source,
    categories: [],
    tags: [],
    shortcut: nil,
    disabled: false,
    timeout: 3.0
  ]

  @doc """
  Creates an EngineRef from a static engine module.
  """
  @spec from_module(module()) :: t()
  def from_module(module) when is_atom(module) do
    config = module.config()
    about = module.about()

    %__MODULE__{
      name: module_to_name(module),
      module: module,
      source: :static,
      categories: normalize_list(config.categories),
      tags: normalize_list(module.tags()),
      shortcut: nil,
      disabled: about.status != :working,
      timeout: 3.0
    }
  end

  defp normalize_list(nil), do: []
  defp normalize_list(list) when is_list(list), do: list
  defp normalize_list(str) when is_binary(str), do: [str]

  @doc """
  Creates an EngineRef from a dynamic engine configuration.
  """
  @spec from_dynamic(map()) :: t()
  def from_dynamic(%{name: name, module: module, config: config}) do
    %__MODULE__{
      name: name,
      module: module,
      source: :dynamic,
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
  """
  @spec about(t()) :: Searex.About.t()
  def about(%__MODULE__{module: module}) do
    module.about()
  end

  @doc """
  Returns the engine's configuration.
  """
  @spec config(t()) :: Searex.Config.t()
  def config(%__MODULE__{module: module}) do
    module.config()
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

  defp module_to_name(module) do
    module
    |> Module.split()
    |> List.last()
    |> Macro.underscore()
  end
end
