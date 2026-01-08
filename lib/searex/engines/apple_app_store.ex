defmodule Searex.Engines.AppleAppStore do
  @moduledoc """
  Apple App Store search engine using iTunes Search API.
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @url "https://itunes.apple.com/search"

  @impl true
  def about do
    %Searex.About{
      website: "https://www.apple.com/app-store/",
      wikidata_id: "Q368215",
      official_api_documentation:
        "https://developer.apple.com/library/archive/documentation/AudioVideo/Conceptual/iTuneSearchAPI/",
      use_official_api: true,
      require_api_key: false,
      results: "JSON",
      status: :broken,
      skip_reason: "API returns empty results for test queries"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: true,
      time_range_support: false,
      categories: ["files", "apps"],
      results_per_page: 30,
      safesearch: true,
      language_support: false,
      max_page: 200
    }
  end

  @impl true
  def tags, do: ~w[apps apple ios itunes]

  @impl true
  def request(query, params \\ %{}) do
    explicit =
      case Map.get(params, "safesearch", 1) do
        safesearch when safesearch > 0 -> "No"
        _ -> "Yes"
      end

    query_params = %{
      "term" => query,
      "media" => "software",
      "explicit" => explicit,
      "limit" => Map.get(params, "per_page", 30),
      "offset" => (Map.get(params, "pageno", 1) - 1) * Map.get(params, "per_page", 30)
    }

    [
      url: @url,
      params: query_params,
      headers: [{"accept", "application/json"}]
    ]
    |> Req.get()
    |> case do
      {:ok, %{status: 200, body: _body} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"results" => results}) do
    Enum.map(results, &format_result/1)
  end

  def response(_), do: []

  defp format_result(result) do
    %SearchResult{
      title: result["trackName"],
      url: result["trackViewUrl"],
      content: result["description"] || "",
      author: result["sellerName"],
      published_date: parse_date(result["currentVersionReleaseDate"]),
      thumbnail: result["artworkUrl100"],
      engine: "apple_app_store"
    }
  end

  defp parse_date(nil), do: nil

  defp parse_date(date_string) do
    case DateTime.from_iso8601(date_string) do
      {:ok, datetime, _} -> datetime
      _ -> nil
    end
  end
end
