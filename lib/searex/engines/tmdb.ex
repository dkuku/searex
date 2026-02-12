defmodule Searex.Engines.Tmdb do
  @moduledoc """
  The Movie Database (TMDB) search engine.
  Searches for movies and TV shows.

  See: https://www.themoviedb.org
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @api_url "https://api.themoviedb.org/3/search/multi"

  @impl true
  def request(query, params \\ %{}) do
    api_key = params["api_key"] || ""
    page = params["pageno"] || 1

    query_params =
      URI.encode_query(%{
        "query" => query,
        "page" => page,
        "api_key" => api_key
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
  def response(%{"results" => results}) when is_list(results) do
    Enum.map(results, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(item) do
    media_type = item["media_type"] || "movie"
    id = item["id"]

    title = item["title"] || item["name"] || ""
    overview = item["overview"] || ""

    url = "https://www.themoviedb.org/#{media_type}/#{id}"

    poster_path = item["poster_path"]
    thumbnail = if poster_path, do: "https://image.tmdb.org/t/p/w185#{poster_path}"

    %SearchResult{
      url: url,
      title: title,
      content: overview,
      thumbnail: thumbnail,
      engine: "tmdb"
    }
  end
end
