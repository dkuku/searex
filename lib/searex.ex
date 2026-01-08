defmodule Searex do
  @moduledoc """
  Searex is a metasearch engine library for Elixir, inspired by SearXNG.

  It provides a unified API for searching across 200+ search engines, with support
  for both static (compiled) and dynamic (YAML-configured) engines.

  ## Quick Start

      # Initialize at application startup
      Searex.init()

      # Search specific categories (recommended)
      Searex.query("cats", categories: ["images"])

      # Search specific engines
      Searex.query("react", engines: ["github", "npm"])

      # Search by tags
      Searex.query("linux", tags: ["it"])

      # Explicitly search all engines (use with caution)
      Searex.query("elixir", scope: :all)

      # Get full response with metadata (for APIs)
      Searex.query("machine learning", categories: ["science"], format: :full)

  ## Features

  - **Multi-engine search**: Query 200+ search engines in parallel
  - **Category filtering**: images, videos, news, it, science, files, etc.
  - **Tag filtering**: Filter engines by tags like "code", "wiki", "social"
  - **Dynamic engines**: Define engines in YAML without writing code
  - **Result aggregation**: Merge and score results from multiple sources
  - **Bang syntax**: Quick redirects like `!!g` for Google
  - **URL cleaning**: Remove tracking parameters from URLs
  - **Autocomplete**: Search suggestions from multiple backends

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

  ## For AI Agents

  Use `format: :full` to get structured responses:

      %{
        query: "elixir",
        results: [...],
        engines_used: ["github", "hex", ...],
        engines_failed: [],
        timing_ms: 450
      }
  """

  @doc """
  Initializes Searex by loading dynamic engines from settings.yml.

  Call this at application startup:

      def start(_type, _args) do
        Searex.init()
        # ...
      end

  Returns `{:ok, count}` where count is the number of dynamic engines loaded.
  """
  @spec init() :: {:ok, non_neg_integer()}
  def init do
    Searex.Registry.init()
  end

  @doc """
  Performs a search query across configured search engines.

  **Important**: You must specify at least one filter (engines, categories, tags)
  or explicitly pass `scope: :all` to search all engines.

  Returns a list of search results, or `{:error, :scope_required, message}` if
  no scope is specified.

  ## Parameters

  * `query` - String containing the search terms
  * `opts` - Options for filtering (at least one required):
    - `engines: [String.t()]` - List of engine names to use
    - `categories: [String.t()]` - Filter by categories (e.g., ["images", "videos"])
    - `tags: [String.t()]` - Filter by tags
    - `scope: :all` - Explicitly search all engines
    - `format: :results | :full` - Response format (default: :results)

  ## Examples

      # Search specific categories (recommended)
      Searex.query("cats", categories: ["images"])

      # Search specific engines
      Searex.query("react", engines: ["github", "npm"])

      # Explicitly search all engines
      Searex.query("elixir", scope: :all)

      # Search by category
      Searex.query("cats", categories: ["images"])

      # Get full response for APIs
      Searex.query("machine learning", format: :full)
  """
  @spec query(String.t(), keyword() | map()) :: list(map()) | map()
  def query(query, opts \\ []) do
    query
    |> String.trim()
    |> Searex.Search.search(opts)
  end

  @doc """
  Lists all available engines.

  ## Options

  - `categories: [String.t()]` - Filter by categories
  - `tags: [String.t()]` - Filter by tags
  - `source: :static | :dynamic | :all` - Filter by source (default: :all)

  ## Examples

      Searex.engines()
      Searex.engines(categories: ["images"])
      Searex.engines(tags: ["it", "code"])
  """
  @spec engines(keyword()) :: [Searex.EngineRef.t()]
  def engines(opts \\ []) do
    Searex.Registry.engines(opts)
  end

  @doc """
  Gets an engine by name.

  ## Examples

      {:ok, engine} = Searex.engine("github")
      {:error, :not_found} = Searex.engine("nonexistent")
  """
  @spec engine(String.t()) :: {:ok, Searex.EngineRef.t()} | {:error, :not_found}
  def engine(name) do
    Searex.Registry.get(name)
  end

  @doc """
  Lists all available categories.
  """
  @spec categories() :: [String.t()]
  def categories do
    Searex.Registry.categories()
  end

  @doc """
  Lists all available tags.
  """
  @spec tags() :: [String.t()]
  def tags do
    Searex.Registry.tags()
  end

  @doc """
  Searches a single engine by name.

  ## Examples

      {:ok, results} = Searex.search_engine("github", "elixir")
  """
  @spec search_engine(String.t(), String.t(), map()) :: {:ok, [map()]} | {:error, any()}
  def search_engine(engine_name, query, params \\ %{}) do
    Searex.Search.search_engine(engine_name, query, params)
  end

  @doc """
  Removes tracking parameters from URLs.

  Supports removal of common tracking parameters like:
  * UTM parameters
  * Facebook click IDs
  * Google click IDs
  * And more

  ## Parameters

  * `url` - The URL to clean

  ## Examples

      iex> Searex.clean_url("http://example.com?utm_source=google")
      "http://example.com"
  """
  @spec clean_url(String.t()) :: String.t()
  def clean_url(url) do
    Searex.TrackerUrlRemover.clean_url(url)
  end

  @doc """
  Processes a bang expression and returns the corresponding search engine URL.

  Bang syntax allows quick redirects to other search engines, similar to DuckDuckGo bangs.
  The format is: `<bang> <search terms>`

  ## Parameters

  * `expression` - String containing the bang and search terms

  ## Supported Bangs

  * `ddg` - DuckDuckGo
  * `g` - Google
  * `yt` - YouTube
  * And more (see `Searex.ExternalBangs` for full list)

  ## Examples

      iex> Searex.get_bang_url("ddg elixir")
      {:ok, "http://duckduckgo.com/?q=elixir"}

      iex> Searex.get_bang_url("yt cute cats")
      {:ok, "https://www.youtube.com/results?search_query=cute+cats"}

      iex> Searex.get_bang_url("invalid query")
      {:error, :invalid_bang}

  ## Return Values

  * `{:ok, url}` - Successfully generated URL for the bang search
  * `{:error, :invalid_bang}` - Invalid bang expression or unsupported bang
  """
  @spec get_bang_url(String.t()) :: {:ok, String.t()} | {:error, :invalid_bang}
  def get_bang_url(expression) do
    with [bang, query] <- String.split(expression, " ", parts: 2),
         search_query = %{bang: bang, query: query},
         search_url when is_binary(search_url) <- Searex.ExternalBangs.get_bang_url(search_query) do
      {:ok, search_url}
    else
      _ -> {:error, :invalid_bang}
    end
  end

  @doc """
  Gets search suggestions/autocomplete for a query.

  ## Parameters

  * `query` - The partial search query
  * `opts` - Options:
    - `:backend` - Autocomplete backend (default: `:duckduckgo`)
    - `:locale` - Language/locale code (default: `"en"`)
    - `:timeout` - Request timeout in ms (default: `5000`)

  ## Backends

  Available backends: `:google`, `:duckduckgo`, `:wikipedia`, `:brave`, `:qwant`, `:startpage`

  ## Examples

      Searex.suggest("elixir prog")
      #=> {:ok, ["elixir programming", "elixir programming language", ...]}

      Searex.suggest("elixir", backend: :wikipedia, locale: "en")
      #=> {:ok, ["Elixir (programming language)", "Elixir of life", ...]}
  """
  @spec suggest(String.t(), keyword()) :: {:ok, list(String.t())} | {:error, any()}
  def suggest(query, opts \\ []) do
    Searex.Autocomplete.suggest(query, opts)
  end

  @doc """
  Parses a query string with special syntax.

  Extracts special modifiers and returns a parsed query struct.

  ## Syntax

  - `!engine` - Force specific engine (e.g., `!github`)
  - `!category` - Force category (e.g., `!images`)
  - `!!bang` - External bang redirect (e.g., `!!g` for Google)
  - `:lang` - Force language (e.g., `:de`, `:en-us`)
  - `<timeout` - Set timeout in seconds or ms (e.g., `<3`, `<850`)
  - `!!` - Feeling lucky (redirect to first result)

  ## Examples

      Searex.parse_query("!github elixir")
      #=> %Searex.Query{query: "elixir", engines: [Searex.Engines.GitHub], ...}

      Searex.parse_query("!!g elixir programming")
      #=> %Searex.Query{query: "elixir programming", external_bang: "g", ...}

      Searex.parse_query(":de <3 machine learning")
      #=> %Searex.Query{query: "machine learning", languages: ["de"], timeout_limit: 3.0}
  """
  @spec parse_query(String.t()) :: Searex.Query.t()
  def parse_query(query) do
    Searex.Query.parse(query)
  end

  @doc """
  Performs a search with automatic query parsing.

  Parses the query for special syntax and executes the search
  with the appropriate filters.

  ## Examples

      Searex.search("!github elixir")
      #=> searches only GitHub for "elixir"

      Searex.search(":de python tutorial")
      #=> searches with German language preference
  """
  @spec search(String.t()) :: {:redirect, nil | binary()} | {:results, list(map())}
  def search(raw_query) do
    parsed = Searex.Query.parse(raw_query)

    if parsed.external_bang do
      {:redirect, get_external_bang_url(parsed)}
    else
      params = Searex.Query.to_search_params(parsed)
      {:results, query(parsed.query, params)}
    end
  end

  defp get_external_bang_url(parsed) do
    search_query = %{bang: parsed.external_bang, query: parsed.query}
    Searex.ExternalBangs.get_bang_url(search_query)
  end
end
