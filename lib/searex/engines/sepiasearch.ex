defmodule Searex.Engines.Sepiasearch do
  @moduledoc """
  SepiaSearch video search engine.
  Searches for videos across PeerTube instances.

  See: https://sepiasearch.org
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @api_url "https://sepiasearch.org/api/v1/search/videos"

  @impl true
  def tags, do: ~w[videos peertube]

  @impl true
  def about do
    %Searex.About{
      website: "https://sepiasearch.org/",
      wikidata_id: nil,
      official_api_documentation: "https://docs.joinpeertube.org/api-rest-reference.html",
      use_official_api: true,
      require_api_key: false,
      results: "JSON"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: true,
      time_range_support: true,
      categories: ["videos"],
      results_per_page: 10,
      safesearch: true,
      language_support: true,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    start = (page - 1) * 10

    params = [
      search: URI.encode(query),
      start: start,
      count: 10,
      sort: "-match"
    ]

    case Req.get(@api_url, params: params, headers: [{"accept", "application/json"}]) do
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

  defp parse_result(video) do
    account = video["account"] || %{}

    %SearchResult{
      url: video["url"],
      title: video["name"],
      content: html_to_text(video["description"] || ""),
      thumbnail: video["thumbnailUrl"] || video["previewUrl"],
      author: account["displayName"],
      engine: "sepiasearch"
    }
  end

  defp html_to_text(html) do
    html
    |> String.replace(~r/<[^>]+>/, "")
    |> String.trim()
  end
end
