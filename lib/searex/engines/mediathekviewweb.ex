defmodule Searex.Engines.Mediathekviewweb do
  @moduledoc """
  MediathekViewWeb video search engine.
  Searches for German public TV media library content.

  See: https://mediathekviewweb.de
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @api_url "https://mediathekviewweb.de/api/query"

  @impl true
  def tags, do: ~w[videos german tv]

  @impl true
  def about do
    %Searex.About{
      website: "https://mediathekviewweb.de/",
      wikidata_id: "Q27877380",
      official_api_documentation: "https://gist.github.com/bagbag/a2888478d27de0e989cf777f81fb33de",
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
      categories: ["videos"],
      results_per_page: 10,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    offset = (page - 1) * 10

    body =
      Jason.encode!(%{
        "queries" => [
          %{
            "fields" => ["title", "topic"],
            "query" => query
          }
        ],
        "sortBy" => "timestamp",
        "sortOrder" => "desc",
        "future" => true,
        "offset" => offset,
        "size" => 10
      })

    headers = [
      {"content-type", "text/plain"},
      {"accept", "application/json"}
    ]

    case Req.post(@api_url, body: body, headers: headers) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"result" => %{"results" => results}}) when is_list(results) do
    Enum.map(results, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(item) do
    duration_str = format_duration(item["duration"])
    title = "#{item["channel"]}: #{item["title"]} (#{duration_str})"
    video_url = String.replace(item["url_video_hd"] || item["url_video"] || "", "http://", "https://")

    %SearchResult{
      url: video_url,
      title: title,
      content: item["description"] || "",
      engine: "mediathekviewweb"
    }
  end

  defp format_duration(nil), do: "0:00"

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
end
