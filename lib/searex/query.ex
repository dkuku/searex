defmodule Searex.Query do
  @moduledoc """
  Query parser for special search syntax.

  Parses special prefixes and modifiers from search queries:
  - `!engine` or `!category` - Force specific engine or category
  - `!!bang` - External bang redirect (DuckDuckGo-style)
  - `:language` - Force search language
  - `<timeout` - Set timeout limit (seconds or milliseconds)
  - `!!` - Feeling lucky (redirect to first result)
  """

  alias Searex.ExternalBangs
  alias Searex.Registry

  defstruct [
    :raw_query,
    :query,
    :engines,
    :categories,
    :languages,
    :timeout_limit,
    :external_bang,
    :redirect_to_first_result,
    :specific
  ]

  @type t :: %__MODULE__{
          raw_query: String.t(),
          query: String.t(),
          engines: list(atom()),
          categories: list(String.t()),
          languages: list(String.t()),
          timeout_limit: float() | nil,
          external_bang: String.t() | nil,
          redirect_to_first_result: boolean(),
          specific: boolean()
        }

  def parse(query) when is_binary(query) do
    state = %__MODULE__{
      raw_query: query,
      query: "",
      engines: [],
      categories: [],
      languages: [],
      timeout_limit: nil,
      external_bang: nil,
      redirect_to_first_result: false,
      specific: false
    }

    query
    |> String.split(~r/\s+/)
    |> Enum.reduce(state, &parse_part/2)
    |> finalize()
  end

  defp parse_part("", state), do: state

  defp parse_part("!!" = _part, state) do
    %{state | redirect_to_first_result: true}
  end

  defp parse_part("!!" <> bang, state) when byte_size(bang) > 0 do
    bang = String.downcase(bang)

    case ExternalBangs.get_bang_definition_and_autocomplete(bang) do
      {definition, _} when is_binary(definition) ->
        %{state | external_bang: bang}

      _ ->
        add_query_part(state, "!!" <> bang)
    end
  end

  defp parse_part("!" <> engine_or_category, state) when byte_size(engine_or_category) > 0 do
    value = engine_or_category |> String.downcase() |> String.replace(["-", "_"], " ")

    cond do
      engine = find_engine(value) ->
        %{state | engines: [engine | state.engines], specific: true}

      category = find_category(value) ->
        %{state | categories: [category | state.categories], specific: true}

      true ->
        add_query_part(state, "!" <> engine_or_category)
    end
  end

  defp parse_part(":" <> lang, state) when byte_size(lang) > 0 do
    lang = lang |> String.downcase() |> String.replace("_", "-")

    if valid_language?(lang) do
      %{state | languages: [normalize_language(lang) | state.languages]}
    else
      add_query_part(state, ":" <> lang)
    end
  end

  defp parse_part("<" <> timeout_str, state) when byte_size(timeout_str) > 0 do
    case parse_timeout(timeout_str) do
      {:ok, timeout} ->
        %{state | timeout_limit: timeout}

      :error ->
        add_query_part(state, "<" <> timeout_str)
    end
  end

  defp parse_part(part, state) do
    add_query_part(state, part)
  end

  defp add_query_part(state, part) do
    query =
      case state.query do
        "" -> part
        existing -> existing <> " " <> part
      end

    %{state | query: query}
  end

  defp find_engine(name) do
    engines = Registry.all()

    Enum.find(engines, fn engine ->
      engine_name =
        engine
        |> Module.split()
        |> List.last()
        |> Macro.underscore()
        |> String.replace("_", " ")

      engine_name == name
    end)
  end

  defp find_category(name) do
    categories = Registry.categories()

    if name in categories do
      name
    end
  end

  defp valid_language?(lang) do
    Regex.match?(~r/^[a-z]{2}(-[a-z]{2})?$/, lang) or lang == "auto"
  end

  defp normalize_language(lang) do
    case String.split(lang, "-") do
      [base, region] -> base <> "-" <> String.upcase(region)
      [base] -> base
    end
  end

  defp parse_timeout(str) do
    case Integer.parse(str) do
      {value, ""} when value < 100 ->
        {:ok, value * 1.0}

      {value, ""} when value >= 100 ->
        {:ok, value / 1000.0}

      _ ->
        :error
    end
  end

  defp finalize(state) do
    state = %{state | query: String.trim(state.query)}

    engines =
      case {state.engines, state.categories} do
        {[], []} ->
          []

        {engines, []} ->
          Enum.reverse(engines)

        {[], categories} ->
          categories
          |> Enum.flat_map(&Registry.by_category/1)
          |> Enum.uniq()

        {engines, categories} ->
          category_engines = Enum.flat_map(categories, &Registry.by_category/1)

          Enum.uniq(Enum.reverse(engines, category_engines))
      end

    %{state | engines: engines}
  end

  def to_search_params(%__MODULE__{} = parsed) do
    params = %{}

    params =
      if parsed.engines == [] do
        params
      else
        Map.put(params, :engines, parsed.engines)
      end

    params =
      if parsed.languages == [] do
        params
      else
        Map.put(params, :languages, Enum.reverse(parsed.languages))
      end

    params =
      if parsed.timeout_limit do
        Map.put(params, :timeout, round(parsed.timeout_limit * 1000))
      else
        params
      end

    params
  end
end
