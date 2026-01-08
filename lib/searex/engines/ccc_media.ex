defmodule Searex.Engines.CccMedia do
  @moduledoc """
  media.ccc.de search engine.
  Searches for videos from Chaos Computer Club events.

  See: https://media.ccc.de
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @api_url "https://api.media.ccc.de"

  @impl true
  def tags, do: ~w[videos it conferences]

  @impl true
  def about do
    %Searex.About{
      website: "https://media.ccc.de",
      wikidata_id: nil,
      official_api_documentation: "https://github.com/voc/voctoweb",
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
    page = params["pageno"] || 1
    query_params = URI.encode_query(%{"q" => query, "page" => page})
    search_url = "#{@api_url}/public/events/search?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"events" => events}) when is_list(events) do
    Enum.map(events, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(item) do
    published_date = parse_date(item["date"])
    iframe_src = find_video_url(item["recordings"] || [])
    length = format_length(item["length"])

    %SearchResult{
      url: item["frontend_link"],
      title: item["title"] || "Untitled",
      content: item["description"] || "",
      thumbnail: item["thumb_url"],
      published_date: published_date,
      length: length,
      engine: "ccc_media",
      metadata: iframe_src
    }
  end

  defp find_video_url(recordings) do
    video_recordings =
      Enum.filter(recordings, fn rec ->
        mime = rec["mime_type"] || ""
        String.starts_with?(mime, "video")
      end)

    mp4 = Enum.find(video_recordings, fn rec -> rec["mime_type"] == "video/mp4" end)

    case mp4 do
      nil -> List.first(video_recordings)["recording_url"]
      rec -> rec["recording_url"]
    end
  end

  defp format_length(nil), do: nil
  defp format_length(seconds) when is_integer(seconds), do: seconds

  defp parse_date(nil), do: nil

  defp parse_date(date_string) when is_binary(date_string) do
    case Date.from_iso8601(date_string) do
      {:ok, date} -> date
      _ -> nil
    end
  end
end
