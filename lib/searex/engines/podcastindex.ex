defmodule Searex.Engines.Podcastindex do
  @moduledoc """
  Podcast Index search engine implementation
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @base_url "https://podcastindex.org"

  @impl true
  def request(query, _params \\ %{}) do
    search_url = @base_url <> "/api/search/byterm?q=" <> URI.encode(query)

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200, body: body}} ->
        {:ok,
         %{
           body: body,
           status: 200,
           request_url: search_url
         }}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"feeds" => feeds}) when is_list(feeds) do
    Enum.map(feeds, &format_result/1)
  end

  def response(_), do: []

  defp format_result(feed) do
    %SearchResult{
      url: feed["link"],
      title: feed["title"],
      content: feed["description"] || "",
      thumbnail: feed["image"],
      published_date: parse_timestamp(feed["newestItemPubdate"]),
      metadata: build_metadata(feed),
      engine: "podcastindex"
    }
  end

  defp parse_timestamp(timestamp) when is_integer(timestamp) do
    timestamp
    |> DateTime.from_unix()
    |> case do
      {:ok, datetime} -> datetime
      {:error, _} -> nil
    end
  end

  defp parse_timestamp(_), do: nil

  defp build_metadata(feed) do
    author = feed["author"] || "Unknown Author"
    episode_count = feed["episodeCount"] || 0
    "#{author}, #{episode_count} episodes"
  end
end
