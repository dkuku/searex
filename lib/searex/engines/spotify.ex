defmodule Searex.Engines.Spotify do
  @moduledoc """
  Spotify music search engine.
  Searches for tracks, albums, and artists on Spotify.

  See: https://open.spotify.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://api.spotify.com/v1"

  @impl true
  def tags, do: ~w[music audio]

  @impl true
  def about do
    %Searex.About{
      website: "https://open.spotify.com",
      wikidata_id: "Q689141",
      official_api_documentation: "https://developer.spotify.com/documentation/web-api/",
      use_official_api: true,
      require_api_key: true,
      results: "JSON"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: true,
      time_range_support: false,
      categories: ["music"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    offset = (page - 1) * 20
    access_token = params["access_token"] || Application.get_env(:searex, :spotify_access_token, "")

    query_params =
      URI.encode_query(%{
        "q" => query,
        "type" => "track,album,artist",
        "limit" => 20,
        "offset" => offset
      })

    search_url = "#{@base_url}/search?#{query_params}"

    headers = [
      {"accept", "application/json"},
      {"authorization", "Bearer #{access_token}"}
    ]

    case Req.get(search_url, headers: headers) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:ok, %{status: 401}} ->
        {:error, :unauthorized}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"tracks" => %{"items" => tracks}}) when is_list(tracks) do
    Enum.map(tracks, &parse_track/1)
  end

  def response(_), do: []

  defp parse_track(track) do
    artists = Enum.map_join(track["artists"] || [], ", ", & &1["name"])
    album = get_in(track, ["album", "name"])
    thumbnail = track |> get_in(["album", "images"]) |> List.first() |> get_in(["url"])
    duration_ms = track["duration_ms"] || 0
    duration = format_duration(duration_ms)

    %SearchResult{
      url: track["external_urls"]["spotify"],
      title: track["name"],
      content: "by #{artists} | Album: #{album}",
      thumbnail: thumbnail,
      author: artists,
      length: duration,
      engine: "spotify"
    }
  end

  defp format_duration(ms) do
    total_seconds = div(ms, 1000)
    minutes = div(total_seconds, 60)
    seconds = rem(total_seconds, 60)
    "#{minutes}:#{String.pad_leading("#{seconds}", 2, "0")}"
  end
end
