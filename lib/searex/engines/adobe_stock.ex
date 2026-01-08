defmodule Searex.Engines.AdobeStock do
  @moduledoc """
  Adobe Stock search engine.
  Searches for royalty-free assets on Adobe Stock.

  See: https://stock.adobe.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.Image

  @base_url "https://stock.adobe.com"

  @impl true
  def tags, do: ~w[images stock photos]

  @impl true
  def about do
    %Searex.About{
      website: "https://stock.adobe.com/",
      wikidata_id: "Q5977430",
      official_api_documentation: nil,
      use_official_api: false,
      require_api_key: false,
      results: "JSON"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: true,
      time_range_support: false,
      categories: ["images"],
      results_per_page: 10,
      safesearch: false,
      language_support: true,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1

    query_params =
      URI.encode_query(%{
        "k" => query,
        "limit" => 10,
        "order" => "relevance",
        "search_page" => page,
        "search_type" => "pagination",
        "filters[content_type:photo]" => 1,
        "filters[content_type:illustration]" => 1,
        "filters[content_type:image]" => 1
      })

    search_url = "#{@base_url}/de/Ajax/Search?#{query_params}"

    headers = [
      {"accept", "application/json"},
      {"accept-language", "en-US,en;q=0.5"}
    ]

    case Req.get(search_url, headers: headers) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"items" => items}) when is_list(items) do
    Enum.map(items, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(item) do
    %Image{
      name: item["title"],
      url: item["content_url"],
      img_src: item["content_thumb_extra_large_url"],
      thumbnail: item["thumbnail_url"],
      creators: [{item["author"]}],
      engine: "adobe_stock"
    }
  end
end
