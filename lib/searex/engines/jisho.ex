defmodule Searex.Engines.Jisho do
  @moduledoc """
  Jisho Japanese dictionary search engine.
  Searches for Japanese words and kanji on Jisho.

  See: https://jisho.org
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://jisho.org"

  @impl true
  def tags, do: ~w[dictionary japanese]

  @impl true
  def about do
    %Searex.About{
      website: "https://jisho.org",
      wikidata_id: nil,
      official_api_documentation: "https://jisho.org/forum/54fefc1f6e73340b1f160000-is-there-any-kind-of-search-api",
      use_official_api: true,
      require_api_key: false,
      results: "JSON"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: true,
      time_range_support: false,
      categories: ["dictionaries"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1

    query_params = URI.encode_query(%{"keyword" => query, "page" => page})
    search_url = "#{@base_url}/api/words?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"data" => data}) when is_list(data) do
    Enum.map(data, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(item) do
    slug = item["slug"]
    japanese = List.first(item["japanese"]) || %{}
    word = japanese["word"] || japanese["reading"] || slug
    reading = japanese["reading"] || ""

    senses = item["senses"] || []

    definitions =
      senses
      |> Enum.take(3)
      |> Enum.map_join("; ", fn sense ->
        Enum.join(sense["english_definitions"] || [], ", ")
      end)

    parts_of_speech =
      senses
      |> Enum.flat_map(fn sense -> sense["parts_of_speech"] || [] end)
      |> Enum.uniq()
      |> Enum.take(3)
      |> Enum.join(", ")

    title = if reading != "" && reading != word, do: "#{word} (#{reading})", else: word

    %SearchResult{
      url: "#{@base_url}/word/#{slug}",
      title: title,
      content: definitions,
      engine: "jisho",
      metadata: parts_of_speech
    }
  end
end
