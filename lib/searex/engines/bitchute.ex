defmodule Searex.Engines.Bitchute do
  @moduledoc """
  BitChute video search.
  Searches for videos on BitChute.

  See: https://bitchute.com
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Http
  alias Searex.Results.SearchResult

  @api_url "https://api.bitchute.com/api/beta/search/videos"

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    offset = (page - 1) * 20

    body = %{
      "offset" => offset,
      "limit" => 20,
      "query" => query,
      "sensitivity_id" => "normal",
      "sort" => "new"
    }

    Http.post_json(@api_url, body)
  end

  @impl true
  def response(%{"videos" => videos}) do
    Enum.map(videos, &format_result/1)
  end

  def response(_), do: []

  defp format_result(item) do
    video_id = item["video_id"]
    channel = item["channel"] || %{}

    %SearchResult{
      url: "https://www.bitchute.com/video/#{video_id}",
      title: item["video_name"],
      content: item["description"] || "",
      author: channel["channel_name"],
      published_date: parse_date(item["date_published"]),
      thumbnail: item["thumbnail_url"],
      engine: "bitchute",
      metadata: "Views: #{item["view_count"]} | Duration: #{item["duration"]}"
    }
  end

  defp parse_date(nil), do: nil

  defp parse_date(date_string) when is_binary(date_string) do
    case DateTime.from_iso8601(date_string) do
      {:ok, datetime, _} -> datetime
      _ -> nil
    end
  end
end
