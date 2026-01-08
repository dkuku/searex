defmodule Searex.Engines.YandexMusic do
  @moduledoc """
  Yandex Music search.
  Searches for music tracks on Yandex.Music.

  Note: Only available in select countries.
  See: https://music.yandex.ru
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://music.yandex.ru"
  @search_url "#{@base_url}/handlers/music-search.jsx"

  @impl true
  def tags, do: ~w[music audio russian]

  @impl true
  def about do
    %Searex.About{
      website: "https://music.yandex.ru",
      wikidata_id: "Q4537983",
      official_api_documentation: nil,
      use_official_api: false,
      require_api_key: false,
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
    query_params = URI.encode_query(%{"text" => query, "page" => page - 1})
    search_url = "#{@search_url}?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200, body: body}} ->
        {:ok, %{body: body, status: 200, request_url: search_url}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"tracks" => %{"items" => items}}) do
    items
    |> Enum.filter(&(&1["type"] == "music"))
    |> Enum.map(&format_result/1)
  end

  def response(_), do: []

  defp format_result(result) do
    track_id = result["id"]
    album_id = get_in(result, ["albums", 0, "id"]) || 0
    album_title = get_in(result, ["albums", 0, "title"]) || ""
    artist_name = get_in(result, ["artists", 0, "name"]) || ""

    url = "#{@base_url}/album/#{album_id}/track/#{track_id}"
    content = "[#{album_title}] #{artist_name} - #{result["title"]}"
    iframe_src = "#{@base_url}/iframe/track/#{track_id}/#{album_id}"

    %SearchResult{
      url: url,
      title: result["title"],
      content: content,
      engine: "yandex_music",
      metadata: iframe_src
    }
  end
end
