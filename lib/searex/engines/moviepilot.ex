defmodule Searex.Engines.Moviepilot do
  @moduledoc """
  Moviepilot search engine.
  Searches for movies on Moviepilot (German movie database).

  See: https://www.moviepilot.de
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://www.moviepilot.de"

  @impl true
  def tags, do: ~w[movies german]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.moviepilot.de",
      wikidata_id: "Q1508561",
      official_api_documentation: nil,
      use_official_api: false,
      require_api_key: false,
      results: "JSON"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: false,
      time_range_support: false,
      categories: ["movies"],
      results_per_page: 10,
      safesearch: false,
      language_support: false,
      max_page: 1
    }
  end

  @impl true
  def request(query, _params \\ %{}) do
    query_params = URI.encode_query(%{"q" => query})
    search_url = "#{@base_url}/api/search?#{query_params}"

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
    type = item["type"]
    slug = item["slug"]

    url =
      case type do
        "movie" -> "#{@base_url}/filme/#{slug}"
        "serie" -> "#{@base_url}/serie/#{slug}"
        "person" -> "#{@base_url}/people/#{slug}"
        _ -> "#{@base_url}/#{slug}"
      end

    %SearchResult{
      url: url,
      title: item["title"] || item["name"],
      content: item["abstract"] || "",
      thumbnail: item["poster"],
      engine: "moviepilot"
    }
  end
end
