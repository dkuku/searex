defmodule Searex.Engines.InternetArchive do
  @moduledoc """
  Internet Archive search engine.
  Searches the Wayback Machine and archive.org collections.

  See: https://archive.org
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @api_url "https://archive.org/advancedsearch.php"

  @impl true
  def tags, do: ~w[archive web history]

  @impl true
  def about do
    %Searex.About{
      website: "https://archive.org/",
      wikidata_id: "Q461",
      official_api_documentation: "https://archive.org/developers/",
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
      categories: ["general"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1

    query_params =
      URI.encode_query(%{
        "q" => query,
        "output" => "json",
        "rows" => 20,
        "page" => page
      })

    search_url = "#{@api_url}?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"response" => %{"docs" => docs}}) when is_list(docs) do
    Enum.map(docs, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(doc) do
    identifier = doc["identifier"]

    %SearchResult{
      url: "https://archive.org/details/#{identifier}",
      title: doc["title"] || identifier,
      content: doc["description"] || "",
      engine: "internet_archive"
    }
  end
end
