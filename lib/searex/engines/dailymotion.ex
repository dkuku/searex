defmodule Searex.Engines.Dailymotion do
  @moduledoc """
  Dailymotion video search engine.
  Searches for videos on Dailymotion.

  See: https://www.dailymotion.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @api_url "https://api.dailymotion.com/videos"

  @impl true
  def tags, do: ~w[videos]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.dailymotion.com",
      wikidata_id: "Q769222",
      official_api_documentation: "https://developers.dailymotion.com/api/",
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
      results_per_page: 20,
      safesearch: true,
      language_support: true,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    family_filter = if params["safesearch"], do: "true", else: "false"

    fields = "allow_embed,description,title,created_time,duration,url,thumbnail_360_url,id"

    query_params =
      URI.encode_query(%{
        "search" => query,
        "page" => page,
        "limit" => 20,
        "family_filter" => family_filter,
        "fields" => fields,
        "sort" => "relevance"
      })

    search_url = "#{@api_url}?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"list" => results}) when is_list(results) do
    Enum.map(results, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(item) do
    published_date = parse_timestamp(item["created_time"])
    duration = format_duration(item["duration"])
    thumbnail = String.replace(item["thumbnail_360_url"] || "", "http://", "https://")

    content =
      case item["description"] do
        desc when is_binary(desc) and byte_size(desc) > 300 ->
          String.slice(desc, 0, 300) <> "..."

        desc when is_binary(desc) ->
          desc

        _ ->
          ""
      end

    %SearchResult{
      url: item["url"],
      title: item["title"],
      content: content,
      thumbnail: thumbnail,
      length: duration,
      published_date: published_date,
      engine: "dailymotion"
    }
  end

  defp parse_timestamp(nil), do: nil

  defp parse_timestamp(timestamp) when is_integer(timestamp) do
    DateTime.from_unix!(timestamp)
  end

  defp parse_timestamp(_), do: nil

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
end
