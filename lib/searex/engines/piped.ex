defmodule Searex.Engines.Piped do
  @moduledoc """
  Piped video search engine.
  An alternative privacy-friendly YouTube frontend.

  See: https://piped.video
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @backend_url "https://pipedapi.kavin.rocks"
  @frontend_url "https://piped.video"

  @impl true
  def tags, do: ~w[videos youtube]

  @impl true
  def about do
    %Searex.About{
      website: "https://github.com/TeamPiped/Piped/",
      wikidata_id: "Q107565255",
      official_api_documentation: "https://docs.piped.video/docs/api-documentation/",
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
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    filter = params["filter"] || "videos"

    query_params = URI.encode_query(%{"q" => query, "filter" => filter})
    search_url = "#{@backend_url}/search?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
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
    url = @frontend_url <> (item["url"] || "")
    duration = format_duration(item["duration"])
    views = item["views"]
    published_date = parse_timestamp(item["uploaded"])

    %SearchResult{
      url: url,
      title: item["title"] || "",
      content: item["shortDescription"] || "",
      thumbnail: item["thumbnail"],
      author: item["uploaderName"],
      length: duration,
      views: views,
      published_date: published_date,
      engine: "piped"
    }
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

  defp parse_timestamp(nil), do: nil
  defp parse_timestamp(-1), do: nil

  defp parse_timestamp(ms) when is_integer(ms) do
    DateTime.from_unix!(div(ms, 1000))
  end

  defp parse_timestamp(_), do: nil
end
