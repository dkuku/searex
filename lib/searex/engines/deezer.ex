defmodule Searex.Engines.Deezer do
  @moduledoc """
  Deezer music search.
  Searches for music tracks on Deezer.

  See: https://deezer.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @api_url "https://api.deezer.com/search"
  @iframe_base "https://www.deezer.com/plugins/player?type=tracks&id="

  @impl true
  def tags, do: ~w[music audio streaming]

  @impl true
  def about do
    %Searex.About{
      website: "https://deezer.com",
      wikidata_id: "Q602243",
      official_api_documentation: "https://developers.deezer.com/",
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
      categories: ["music"],
      results_per_page: 25,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    offset = (page - 1) * 25

    query_params = URI.encode_query(%{"q" => query, "index" => offset})
    search_url = "#{@api_url}?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200, body: body}} ->
        {:ok, %{body: body, status: 200, request_url: search_url}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"data" => data}) do
    data
    |> Enum.filter(&(&1["type"] == "track"))
    |> Enum.map(&format_result/1)
  end

  def response(_), do: []

  defp format_result(result) do
    url = result["link"]
    url = if String.starts_with?(url, "http://"), do: "https" <> String.slice(url, 4..-1//1), else: url

    content = "#{result["artist"]["name"]} - #{result["album"]["title"]} - #{result["title"]}"
    iframe_src = "#{@iframe_base}#{result["id"]}"

    %SearchResult{
      url: url,
      title: result["title"],
      content: content,
      engine: "deezer",
      metadata: iframe_src
    }
  end
end
