defmodule Searex.Registry do
  @moduledoc """
  Unified engine registry for discovery and filtering.

  Provides a single interface for all search engines, whether they are:
  - **Static engines**: Elixir modules in `lib/searex/engines/`
  - **Dynamic engines**: Loaded from `priv/settings.yml` at runtime

  ## Initialization

  Call `init/0` at application startup to load dynamic engines:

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

  @static_engines [
    Searex.Engines.Acfun,
    Searex.Engines.AdobeStock,
    Searex.Engines.Ads,
    Searex.Engines.Ahmia,
    Searex.Engines.Alpinelinux,
    Searex.Engines.AnnasArchive,
    Searex.Engines.Ansa,
    Searex.Engines.ApkMirror,
    Searex.Engines.AppleAppStore,
    Searex.Engines.AppleMaps,
    Searex.Engines.Archlinux,
    Searex.Engines.Arxiv,
    Searex.Engines.Artic,
    Searex.Engines.Ask,
    Searex.Engines.Baidu,
    Searex.Engines.Bandcamp,
    Searex.Engines.Bilibili,
    Searex.Engines.Bing,
    Searex.Engines.Brave,
    Searex.Engines.Bitbucket,
    Searex.Engines.Bitchute,
    Searex.Engines.Bpb,
    Searex.Engines.Bt4g,
    Searex.Engines.CccMedia,
    Searex.Engines.Chefkoch,
    Searex.Engines.Codeberg,
    Searex.Engines.Core,
    Searex.Engines.Cppreference,
    Searex.Engines.Crossref,
    Searex.Engines.CurrencyConvert,
    Searex.Engines.Dailymotion,
    Searex.Engines.Deezer,
    Searex.Engines.DeepL,
    Searex.Engines.Destatis,
    Searex.Engines.Deviantart,
    Searex.Engines.Dictzone,
    Searex.Engines.Digbt,
    Searex.Engines.Discourse,
    Searex.Engines.DockerHub,
    Searex.Engines.Dokuwiki,
    Searex.Engines.Duden,
    Searex.Engines.DuckDuckGo,
    Searex.Engines.Emojipedia,
    Searex.Engines.Etools,
    Searex.Engines.FDroid,
    Searex.Engines.FindThatMeme,
    Searex.Engines.Flickr,
    Searex.Engines.FlickrNoapi,
    Searex.Engines.Forgejo,
    Searex.Engines.Freesound,
    Searex.Engines.Frinkiac,
    Searex.Engines.Fyyd,
    Searex.Engines.Geizhals,
    Searex.Engines.Genius,
    Searex.Engines.Google,
    Searex.Engines.GooglePlay,
    Searex.Engines.GoogleScholar,
    Searex.Engines.Gitbook,
    Searex.Engines.Gitea,
    Searex.Engines.GitHub,
    Searex.Engines.GitHubCode,
    Searex.Engines.GitLab,
    Searex.Engines.Gogs,
    Searex.Engines.Goodreads,
    Searex.Engines.HackerNews,
    Searex.Engines.Huggingface,
    Searex.Engines.Jisho,
    Searex.Engines.Imdb,
    Searex.Engines.IlPost,
    Searex.Engines.Imgur,
    Searex.Engines.Ina,
    Searex.Engines.InternetArchive,
    Searex.Engines.Invidious,
    Searex.Engines.Ipernity,
    Searex.Engines.Iqiyi,
    Searex.Engines.LibRs,
    Searex.Engines.LibraryGenesis,
    Searex.Engines.Lastfm,
    Searex.Engines.Lemmy,
    Searex.Engines.Kickass,
    Searex.Engines.Libretranslate,
    Searex.Engines.Lingva,
    Searex.Engines.Livespace,
    Searex.Engines.Loc,
    Searex.Engines.Marginalia,
    Searex.Engines.Mastodon,
    Searex.Engines.MaterialIcons,
    Searex.Engines.Mediathekviewweb,
    Searex.Engines.Mdn,
    Searex.Engines.Metacpan,
    Searex.Engines.MicrosoftLearn,
    Searex.Engines.Mojeek,
    Searex.Engines.Mixcloud,
    Searex.Engines.Moviepilot,
    Searex.Engines.MullvadLeta,
    Searex.Engines.Mwmbl,
    Searex.Engines.Mymemory,
    Searex.Engines.Naver,
    Searex.Engines.Npms,
    Searex.Engines.Ninegag,
    Searex.Engines.Nyaa,
    Searex.Engines.Odysee,
    Searex.Engines.Onesearch,
    Searex.Engines.Ollama,
    Searex.Engines.Openclipart,
    Searex.Engines.Openaire,
    Searex.Engines.Openlibrary,
    Searex.Engines.Openrepos,
    Searex.Engines.Opensemantic,
    Searex.Engines.Openstreetmap,
    Searex.Engines.Openverse,
    Searex.Engines.Packages.Crates,
    Searex.Engines.Packages.Hex,
    Searex.Engines.Packages.Npm,
    Searex.Engines.Packages.RubyGems,
    Searex.Engines.Peertube,
    Searex.Engines.Photon,
    Searex.Engines.Pinterest,
    Searex.Engines.Piped,
    Searex.Engines.Piratebay,
    Searex.Engines.Pixabay,
    Searex.Engines.Podcastindex,
    Searex.Engines.Presearch,
    Searex.Engines.Pubmed,
    Searex.Engines.PyPI,
    Searex.Engines.Qwant,
    Searex.Engines.RadioBrowser,
    Searex.Engines.Recoll,
    Searex.Engines.Reddit,
    Searex.Engines.Repology,
    Searex.Engines.Reuters,
    Searex.Engines.Rottentomatoes,
    Searex.Engines.Rumble,
    Searex.Engines.SearchcodeCode,
    Searex.Engines.SearxEngine,
    Searex.Engines.SearxngJson,
    Searex.Engines.Selfhst,
    Searex.Engines.SemanticScholar,
    Searex.Engines.Sepiasearch,
    Searex.Engines.Seznam,
    Searex.Engines.Solidtorrents,
    Searex.Engines.Sourcehut,
    Searex.Engines.Soundcloud,
    Searex.Engines.Springer,
    Searex.Engines.Spotify,
    Searex.Engines.Startpage,
    Searex.Engines.StackExchange,
    Searex.Engines.Steam,
    Searex.Engines.Stract,
    Searex.Engines.Svgrepo,
    Searex.Engines.Tagesschau,
    Searex.Engines.Tineye,
    Searex.Engines.Tmdb,
    Searex.Engines.Tootfinder,
    Searex.Engines.Torznab,
    Searex.Engines.Twitter,
    Searex.Engines.Unsplash,
    Searex.Engines.Vimeo,
    Searex.Engines.Voidlinux,
    Searex.Engines.Wallhaven,
    Searex.Engines.Wikibooks,
    Searex.Engines.Wikicommons,
    Searex.Engines.Wikidata,
    Searex.Engines.Wikispecies,
    Searex.Engines.Wikipedia,
    Searex.Engines.Wolframalpha,
    Searex.Engines.Wordnik,
    Searex.Engines.X337,
    Searex.Engines.XpathEngine,
    Searex.Engines.Yacy,
    Searex.Engines.Yggtorrent,
    Searex.Engines.Yahoo,
    Searex.Engines.Yandex,
    Searex.Engines.YandexMusic,
    Searex.Engines.Yep,
    Searex.Engines.Youtube,
    Searex.Engines.Zlibrary
  ]

  @doc """
  Initializes the registry by loading dynamic engines from settings.yml.

  Call this at application startup:

      Searex.Registry.init()

  Returns `{:ok, count}` where count is the number of dynamic engines loaded.
  """
  @spec init() :: {:ok, non_neg_integer()}
  def init do
    # Load disabled engines config
    DisabledEngines.load()

    # Load dynamic engines from settings.yml
    dynamic_refs = load_dynamic_engine_refs()
    :persistent_term.put(:searex_dynamic_engine_refs, dynamic_refs)
    {:ok, length(dynamic_refs)}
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
  def all([]), do: @static_engines
  def all(include_dynamic: false), do: @static_engines
  def all(include_dynamic: true), do: @static_engines ++ dynamic_engine_modules()

  @doc false
  def static_engines, do: @static_engines

  @doc false
  def by_category(category, opts \\ []) do
    include_dynamic = Keyword.get(opts, :include_dynamic, false)

    [categories: [category], source: if(include_dynamic, do: :all, else: :static)]
    |> engines()
    |> Enum.map(& &1.module)
  end

  @doc false
  def by_tag(tag, opts \\ []) do
    include_dynamic = Keyword.get(opts, :include_dynamic, false)

    [tags: [tag], source: if(include_dynamic, do: :all, else: :static)]
    |> engines()
    |> Enum.map(& &1.module)
  end

  @doc false
  def by_tags(tags, opts \\ []) when is_list(tags) do
    include_dynamic = Keyword.get(opts, :include_dynamic, false)

    [tags: tags, source: if(include_dynamic, do: :all, else: :static)]
    |> engines()
    |> Enum.map(& &1.module)
  end

  # Private helpers

  defp all_refs(:static), do: static_engine_refs()
  defp all_refs(:dynamic), do: dynamic_engine_refs()
  defp all_refs(:all), do: static_engine_refs() ++ dynamic_engine_refs()

  defp static_engine_refs do
    Enum.map(@static_engines, &EngineRef.from_module/1)
  end

  defp dynamic_engine_refs do
    case :persistent_term.get(:searex_dynamic_engine_refs, nil) do
      nil -> []
      refs -> refs
    end
  end

  defp dynamic_engine_modules do
    Enum.map(dynamic_engine_refs(), & &1.module)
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
