defmodule Searex.Engines.Genius do
  @moduledoc """
  Genius lyrics search engine.
  Searches for song lyrics on Genius.

  See: https://genius.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @api_url "https://genius.com/api"

  @impl true
  def tags, do: ~w[music lyrics]

  @impl true
  def about do
    %Searex.About{
      website: "https://genius.com",
      wikidata_id: "Q3419343",
      official_api_documentation: "https://docs.genius.com/",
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
      categories: ["music"],
      results_per_page: 10,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1

    query_params =
      URI.encode_query(%{
        "q" => query,
        "per_page" => 5,
        "page" => page
      })

    search_url = "#{@api_url}/search/multi?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"response" => %{"sections" => sections}}) when is_list(sections) do
    sections
    |> Enum.flat_map(fn section -> section["hits"] || [] end)
    |> Enum.map(&parse_hit/1)
    |> Enum.reject(&is_nil/1)
  end

  def response(_), do: []

  defp parse_hit(%{"type" => type, "result" => result}) do
    case type do
      t when t in ["lyric", "song"] -> parse_song(result)
      "artist" -> parse_artist(result)
      "album" -> parse_album(result)
      _ -> nil
    end
  end

  defp parse_hit(_), do: nil

  defp parse_song(result) do
    published_date = parse_unix_timestamp(result["lyrics_updated_at"])

    %SearchResult{
      url: result["url"],
      title: result["full_title"],
      content: result["title_with_featured"] || "",
      thumbnail: result["song_art_image_thumbnail_url"],
      published_date: published_date,
      engine: "genius"
    }
  end

  defp parse_artist(result) do
    %SearchResult{
      url: result["url"],
      title: result["name"],
      content: "",
      thumbnail: result["image_url"],
      engine: "genius"
    }
  end

  defp parse_album(result) do
    year = get_in(result, ["release_date_components", "year"])

    content =
      case year do
        nil -> result["name_with_artist"] || result["name"] || ""
        y -> "#{y} / #{result["name_with_artist"] || result["name"] || ""}"
      end

    %SearchResult{
      url: result["url"],
      title: result["full_title"],
      content: String.trim(content),
      thumbnail: result["cover_art_url"],
      engine: "genius"
    }
  end

  defp parse_unix_timestamp(nil), do: nil

  defp parse_unix_timestamp(timestamp) when is_integer(timestamp) do
    DateTime.from_unix!(timestamp)
  end
end
