defmodule Searex.Engines.Marginalia do
  @moduledoc """
  Marginalia search engine.
  An independent search engine focusing on non-commercial content.

  See: https://search.marginalia.nu
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://api.marginalia.nu"

  @impl true
  def tags, do: ~w[general web]

  @impl true
  def about do
    %Searex.About{
      website: "https://search.marginalia.nu/",
      wikidata_id: nil,
      official_api_documentation: "https://api.marginalia.nu/",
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
      language_support: false,
      max_page: 1
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    count = params["count"] || 20

    query_params = URI.encode_query(%{"query" => query, "count" => count, "index" => 0})
    search_url = "#{@base_url}/public/search/#{URI.encode(query)}?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"results" => results}) when is_list(results) do
    Enum.map(results, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(item) do
    %SearchResult{
      url: item["url"],
      title: item["title"],
      content: item["description"] || "",
      engine: "marginalia"
    }
  end
end
