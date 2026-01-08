defmodule Searex.Search do
  @moduledoc """
  Unified search across all engines with parallel execution and result aggregation.

  This module provides the core search functionality, executing queries across
  multiple engines in parallel and merging/scoring results.

  **Important**: You must specify at least one filter (engines, categories, tags)
  or explicitly pass `scope: :all` to search all engines.

  ## Usage

      # Search specific categories (recommended)
      Searex.Search.search("cats", categories: ["images"])

      # Search with specific engines
      Searex.Search.search("react", engines: ["github", "npm"])

      # Search by tags
      Searex.Search.search("linux", tags: ["it"])

      # Explicitly search all engines
      Searex.Search.search("elixir", scope: :all)

      # Get structured response for APIs
      Searex.Search.search("machine learning", categories: ["science"], format: :full)

  ## Options

  - `engines: [String.t()]` - List of engine names to use
  - `categories: [String.t()]` - Filter engines by categories
  - `tags: [String.t()]` - Filter engines by tags
  - `scope: :all` - Explicitly search all engines (required if no filters)
  - `timeout: integer()` - Request timeout in ms (default: 3000)
  - `format: :results | :full` - Response format (default: :results)
  """

  alias Searex.EngineRef
  alias Searex.Registry
  alias Searex.Scoreable

  @type search_opts :: [
          engines: [String.t()],
          categories: [String.t()],
          tags: [String.t()],
          scope: :all,
          timeout: pos_integer(),
          format: :results | :full
        ]

  @type search_result :: %{
          query: String.t(),
          results: [map()],
          engines_used: [String.t()],
          engines_failed: [String.t()],
          timing_ms: non_neg_integer()
        }

  @doc """
  Performs a search across configured engines.

  ## Parameters

  - `query` - The search query string
  - `opts` - Search options (see module docs)

  ## Returns

  When `format: :results` (default): List of search results sorted by score.
  When `format: :full`: Map with query, results, engines used, and timing info.
  """
  @spec search(String.t(), keyword() | map()) :: [map()] | search_result()
  def search(query, opts \\ [])

  def search(query, opts) when is_list(opts) do
    search(query, Map.new(opts))
  end

  def search(query, %{} = params) do
    case validate_scope(params) do
      :ok ->
        do_search(query, params)

      {:error, :no_scope} ->
        {:error, :scope_required,
         "Must specify engines, categories, tags, or scope: :all"}
    end
  end

  defp do_search(query, params) do
    start_time = System.monotonic_time(:millisecond)
    format = Map.get(params, :format, :results)

    engine_refs = get_engine_refs(params)
    {results, engines_used, engines_failed} = execute_search(query, engine_refs, params)

    scored_results =
      results
      |> score_and_merge(query)
      |> Enum.sort_by(& &1.score, :desc)

    case format do
      :full ->
        %{
          query: query,
          results: scored_results,
          engines_used: engines_used,
          engines_failed: engines_failed,
          timing_ms: System.monotonic_time(:millisecond) - start_time
        }

      _ ->
        scored_results
    end
  end

  @doc """
  Searches a single engine by name.

  ## Examples

      {:ok, results} = Searex.Search.search_engine("github", "elixir")
      {:error, :not_found} = Searex.Search.search_engine("nonexistent", "test")
  """
  @spec search_engine(String.t(), String.t(), map()) ::
          {:ok, [map()]} | {:error, :not_found | any()}
  def search_engine(engine_name, query, params \\ %{}) do
    case Registry.get(engine_name) do
      {:ok, ref} ->
        case EngineRef.request(ref, query, params) do
          {:ok, %{body: body}} ->
            results = EngineRef.response(ref, body)
            {:ok, results}

          {:error, reason} ->
            {:error, reason}
        end

      {:error, :not_found} ->
        {:error, :not_found}
    end
  end

  # Private implementation

  defp get_engine_refs(%{engines: engine_names}) when is_list(engine_names) do
    engine_names
    |> Enum.map(&Registry.get/1)
    |> Enum.filter(&match?({:ok, _}, &1))
    |> Enum.map(fn {:ok, ref} -> ref end)
  end

  defp get_engine_refs(%{category: category}) do
    Registry.engines(categories: [category])
  end

  defp get_engine_refs(%{categories: categories}) when is_list(categories) do
    Registry.engines(categories: categories)
  end

  defp get_engine_refs(%{tags: tags}) when is_list(tags) do
    Registry.engines(tags: tags)
  end

  defp get_engine_refs(%{tag: tag}) do
    Registry.engines(tags: [tag])
  end

  defp get_engine_refs(%{scope: :all}) do
    Registry.engines()
  end

  defp get_engine_refs(_) do
    # This should not be reached due to validation, but return empty as safety
    []
  end

  defp validate_scope(%{engines: engines}) when is_list(engines) and engines != [], do: :ok
  defp validate_scope(%{categories: cats}) when is_list(cats) and cats != [], do: :ok
  defp validate_scope(%{category: cat}) when is_binary(cat), do: :ok
  defp validate_scope(%{tags: tags}) when is_list(tags) and tags != [], do: :ok
  defp validate_scope(%{tag: tag}) when is_binary(tag), do: :ok
  defp validate_scope(%{scope: :all}), do: :ok
  defp validate_scope(_), do: {:error, :no_scope}

  defp execute_search(query, engine_refs, _params) do
    results_with_status =
      engine_refs
      |> Flow.from_enumerable(max_demand: 10)
      |> Flow.map(fn ref ->
        try do
          case EngineRef.request(ref, query) do
            {:ok, %{body: body}} ->
              results = EngineRef.response(ref, body)
              {:ok, ref.name, results}

            {:error, reason} ->
              {:error, ref.name, reason}
          end
        rescue
          e -> {:error, ref.name, Exception.message(e)}
        catch
          :exit, reason -> {:error, ref.name, reason}
        end
      end)
      |> Enum.to_list()

    {successes, failures} =
      Enum.split_with(results_with_status, &match?({:ok, _, _}, &1))

    results =
      Enum.flat_map(successes, fn {:ok, _name, results} -> results end)

    engines_used = Enum.map(successes, fn {:ok, name, _} -> name end)
    engines_failed = Enum.map(failures, fn {:error, name, _} -> name end)

    {results, engines_used, engines_failed}
  end

  defp score_and_merge(results, query) do
    results
    |> Enum.with_index()
    |> Enum.map(fn {result, pos} -> Searex.Result.calculate_score(result, query, pos) end)
    |> Enum.group_by(&Scoreable.url/1)
    |> Enum.map(fn {_url, duplicates} ->
      Enum.reduce(duplicates, &merge_results/2)
    end)
  end

  defp merge_results(result1, result2) do
    new_score = result1.score + result2.score
    new_positions = result1.positions ++ result2.positions

    matched1 = Map.get(result1, :matched_terms, [])
    matched2 = Map.get(result2, :matched_terms, [])
    new_matched_terms = Enum.uniq(matched1 ++ matched2)

    Scoreable.update_score(result1, new_score, new_positions, new_matched_terms)
  end
end
