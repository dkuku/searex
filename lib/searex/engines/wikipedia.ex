defmodule Searex.Engines.Wikipedia do
  @moduledoc """
  Wikipedia search engine.
  Searches Wikipedia articles.

  See: https://www.wikipedia.org
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://en.wikipedia.org"

  @impl true
  def tags, do: ~w[general wiki encyclopedia]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.wikipedia.org",
      wikidata_id: "Q52",
      official_api_documentation: "https://en.wikipedia.org/api/rest_v1/",
      use_official_api: true,
      require_api_key: false,
      results: "JSON"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: false,
      time_range_support: false,
      categories: ["general"],
      results_per_page: 20,
      safesearch: false,
      language_support: true,
      max_page: 1
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    lang = params["language"] || "en"
    base = "https://#{lang}.wikipedia.org"

    query_params =
      URI.encode_query(%{
        "action" => "query",
        "list" => "search",
        "srsearch" => query,
        "srlimit" => 20,
        "format" => "json"
      })

    search_url = "#{base}/w/api.php?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, Map.put(response, :base_url, base)}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"query" => %{"search" => results}}) when is_list(results) do
    Enum.map(results, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(item) do
    title = item["title"]
    snippet = html_to_text(item["snippet"] || "")

    %SearchResult{
      url: "#{@base_url}/wiki/#{URI.encode(title)}",
      title: title,
      content: snippet,
      engine: "wikipedia"
    }
  end

  defp html_to_text(html) do
    case Floki.parse_document(html) do
      {:ok, doc} -> Floki.text(doc)
      _ -> html
    end
  end
end
