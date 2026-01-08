defmodule Searex.Engines.Peertube do
  @moduledoc """
  PeerTube video search engine.
  Searches for videos on PeerTube instances via SepiaSearch.

  See: https://sepiasearch.org
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://sepiasearch.org"

  @impl true
  def tags, do: ~w[videos]

  @impl true
  def about do
    %Searex.About{
      website: "https://sepiasearch.org/",
      wikidata_id: "Q107527373",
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
    nsfw = if params["safesearch"], do: "false", else: "both"

    query_params =
      URI.encode_query(%{
        "search" => query,
        "searchTarget" => "search-index",
        "resultType" => "videos",
        "start" => start,
        "count" => 10,
        "sort" => "-match",
        "nsfw" => nsfw
      })

    search_url = "#{@base_url}/api/v1/search/videos?#{query_params}"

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
    channel = get_in(item, ["channel", "displayName"])
    duration = format_duration(item["duration"])
    published_date = parse_date(item["publishedAt"])
    views = item["views"]

    %SearchResult{
      url: item["url"],
      title: item["name"],
      content: html_to_text(item["description"] || ""),
      thumbnail: item["thumbnailUrl"] || item["previewUrl"],
      author: channel,
      length: duration,
      views: views,
      published_date: published_date,
      engine: "peertube"
    }
  end

  defp html_to_text(html) do
    case Floki.parse_document(html) do
      {:ok, doc} -> Floki.text(doc)
      _ -> html
    end
  end

  defp format_duration(nil), do: nil

  defp format_duration(seconds) when is_integer(seconds) do
    hours = div(seconds, 3600)
    minutes = div(rem(seconds, 3600), 60)
    secs = rem(seconds, 60)

    if hours > 0 do
      "#{hours}:#{String.pad_leading("#{minutes}", 2, "0")}:#{String.pad_leading("#{secs}", 2, "0")}"
    else
      "#{minutes}:#{String.pad_leading("#{secs}", 2, "0")}"
    end
  end

  defp format_duration(_), do: nil

  defp parse_date(nil), do: nil

  defp parse_date(date_string) when is_binary(date_string) do
    case DateTime.from_iso8601(date_string) do
      {:ok, datetime, _} -> datetime
      _ -> nil
    end
  end
end
