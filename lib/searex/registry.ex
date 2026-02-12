defmodule Searex.Registry do
  @moduledoc """
  Unified engine registry for discovery and filtering.

  Provides a single interface for all search engines. In the YAML-first architecture,
  ALL engines are defined in `priv/engines.yml` and loaded at runtime.

  ## Engine Types

  - **Generic engines** (`json_engine`, `html_engine`, `xml_engine`): Fully YAML-configured,
    no Elixir module needed
  - **Custom engines** (`custom`): Reference slim Elixir modules that only implement
    `request/2` and `response/1`, with metadata from YAML

  ## Initialization

  Call `init/0` at application startup to load all engines:

      Searex.Registry.init()

  ## Unified API

  All functions return `EngineRef` structs for consistent handling:

      # Get all engines
      Registry.engines()

      # Filter by category
      Registry.engines(categories: ["images", "videos"])

      # Filter by tags
      Registry.engines(tags: ["it", "code"])

      # Get specific engine by name
      Registry.get("github")

      # Search across engines
      Registry.search("elixir", categories: ["it"])

  ## Categories

  Standard categories (from SearXNG):
  - `general` - General web search
  - `images` - Image search
  - `videos` - Video search
  - `news` - News search
  - `music` - Music search
  - `it` - IT/Programming
  - `science` - Scientific papers
  - `files` - File search
  - `social media` - Social networks
  - `map` - Maps/locations
  """

  alias Searex.DisabledEngines
  alias Searex.EngineRef
  alias Searex.Engines.Generic.EngineLoader

  @doc """
  Initializes the registry by loading all engines from engines.yml.

  Call this at application startup:

      Searex.Registry.init()

  Returns `{:ok, count}` where count is the total number of engines loaded.
  """
  @spec init() :: {:ok, non_neg_integer()}
  def init do
    # Load disabled engines config
    DisabledEngines.load()

    # Try loading from engines.yml first (YAML-first approach)
    yaml_refs = EngineLoader.load_engine_refs()

    if yaml_refs != [] do
      # YAML-first: all engines come from engines.yml
      :persistent_term.put(:searex_engine_refs, yaml_refs)
      {:ok, length(yaml_refs)}
    else
      # Fallback: load dynamic engines from settings.yml (legacy)
      dynamic_refs = load_dynamic_engine_refs()
      :persistent_term.put(:searex_dynamic_engine_refs, dynamic_refs)
      {:ok, length(dynamic_refs)}
    end
  end

  @doc """
  Returns all engines as EngineRef structs.

  ## Options

  - `categories: [String.t()]` - Filter by categories (any match)
  - `tags: [String.t()]` - Filter by tags (any match)
  - `enabled_only: boolean` - Only return enabled engines (default: true)
  - `source: :static | :dynamic | :all` - Filter by engine source (default: :all)

  ## Examples

      # All enabled engines
      Registry.engines()

      # Only image engines
      Registry.engines(categories: ["images"])

      # IT engines with specific tags
      Registry.engines(categories: ["it"], tags: ["code", "git"])

      # Include disabled engines
      Registry.engines(enabled_only: false)
  """
  @spec engines(keyword()) :: [EngineRef.t()]
  def engines(opts \\ []) do
    source = Keyword.get(opts, :source, :all)
    enabled_only = Keyword.get(opts, :enabled_only, true)
    categories = Keyword.get(opts, :categories, [])
    tags = Keyword.get(opts, :tags, [])

    source
    |> all_refs()
    |> maybe_filter_enabled(enabled_only)
    |> maybe_filter_categories(categories)
    |> maybe_filter_tags(tags)
  end

  @doc """
  Gets an engine by name, returning an EngineRef.

  ## Examples

      {:ok, engine} = Registry.get("github")
      {:error, :not_found} = Registry.get("nonexistent")
  """
  @spec get(String.t()) :: {:ok, EngineRef.t()} | {:error, :not_found}
  def get(name) when is_binary(name) do
    case Enum.find(all_refs(:all), &(&1.name == name)) do
      nil -> {:error, :not_found}
      ref -> {:ok, ref}
    end
  end

  @doc """
  Gets an engine by name, raising if not found.
  """
  @spec get!(String.t()) :: EngineRef.t()
  def get!(name) when is_binary(name) do
    case get(name) do
      {:ok, ref} -> ref
      {:error, :not_found} -> raise "Engine not found: #{name}"
    end
  end

  @doc """
  Lists all available engine names.

  ## Options

  - `source: :static | :dynamic | :all` - Filter by source (default: :all)
  """
  @spec engine_names(keyword()) :: [String.t()]
  def engine_names(opts \\ []) do
    source = Keyword.get(opts, :source, :all)

    source
    |> all_refs()
    |> Enum.map(& &1.name)
    |> Enum.sort()
  end

  @doc """
  Lists all available categories across all engines.
  """
  @spec categories() :: [String.t()]
  def categories do
    engines()
    |> Enum.flat_map(& &1.categories)
    |> Enum.uniq()
    |> Enum.sort()
  end

  @doc """
  Lists all available tags across all engines.
  """
  @spec tags() :: [String.t()]
  def tags do
    engines()
    |> Enum.flat_map(& &1.tags)
    |> Enum.uniq()
    |> Enum.sort()
  end

  @doc """
  Returns detailed info about an engine.
  """
  @spec info(String.t() | EngineRef.t()) :: map()
  def info(name) when is_binary(name) do
    case get(name) do
      {:ok, ref} -> info(ref)
      {:error, _} -> nil
    end
  end

  def info(%EngineRef{} = ref) do
    %{
      name: ref.name,
      module: ref.module,
      source: ref.source,
      engine_type: ref.engine_type,
      categories: ref.categories,
      tags: ref.tags,
      shortcut: ref.shortcut,
      disabled: ref.disabled,
      timeout: ref.timeout,
      about: EngineRef.about(ref),
      config: EngineRef.config(ref)
    }
  end

  # Legacy API for backwards compatibility
  @doc false
  def all(opts \\ [])
  def all([]), do: all_modules()
  def all(include_dynamic: false), do: all_modules()
  def all(include_dynamic: true), do: all_modules()

  @doc false
  def static_engines, do: all_modules()

  @doc false
  def by_category(category, _opts \\ []) do
    [categories: [category]]
    |> engines()
    |> Enum.map(& &1.module)
  end

  @doc false
  def by_tag(tag, _opts \\ []) do
    [tags: [tag]]
    |> engines()
    |> Enum.map(& &1.module)
  end

  @doc false
  def by_tags(tags, _opts \\ []) when is_list(tags) do
    [tags: tags]
    |> engines()
    |> Enum.map(& &1.module)
  end

  # Private helpers

  defp all_modules do
    all_refs(:all) |> Enum.map(& &1.module)
  end

  defp all_refs(:all), do: yaml_engine_refs() ++ dynamic_engine_refs()
  defp all_refs(:static), do: yaml_engine_refs()
  defp all_refs(:dynamic), do: yaml_engine_refs() ++ dynamic_engine_refs()

  defp yaml_engine_refs do
    :persistent_term.get(:searex_engine_refs, [])
  end

  defp dynamic_engine_refs do
    :persistent_term.get(:searex_dynamic_engine_refs, [])
  end

  defp load_dynamic_engine_refs do
    EngineLoader.load_engines()
    |> Map.values()
    |> Enum.map(fn engine ->
      case EngineLoader.create_engine_module(engine) do
        {:ok, module} ->
          %EngineRef{
            name: engine.name,
            module: module,
            source: :dynamic,
            categories: normalize_list(Map.get(engine.config, :categories, [])),
            tags: normalize_list(Map.get(engine.config, :tags, [])),
            shortcut: Map.get(engine.config, :shortcut),
            disabled: Map.get(engine.config, :disabled, false),
            timeout: Map.get(engine.config, :timeout, 3.0)
          }

        {:error, _} ->
          nil
      end
    end)
    |> Enum.reject(&is_nil/1)
  end

  defp normalize_list(nil), do: []
  defp normalize_list(list) when is_list(list), do: list
  defp normalize_list(str) when is_binary(str), do: [str]

  defp maybe_filter_enabled(refs, true) do
    disabled_names = DisabledEngines.names()

    Enum.reject(refs, fn ref ->
      ref.disabled or ref.name in disabled_names
    end)
  end

  defp maybe_filter_enabled(refs, false), do: refs

  defp maybe_filter_categories(refs, []), do: refs

  defp maybe_filter_categories(refs, categories) do
    Enum.filter(refs, fn ref ->
      Enum.any?(categories, &(&1 in ref.categories))
    end)
  end

  defp maybe_filter_tags(refs, []), do: refs

  defp maybe_filter_tags(refs, tags) do
    Enum.filter(refs, fn ref ->
      Enum.any?(tags, &(&1 in ref.tags))
    end)
  end
end
