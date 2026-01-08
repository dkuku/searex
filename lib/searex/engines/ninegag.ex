defmodule Searex.Engines.Ninegag do
  @moduledoc """
  9GAG search engine.
  Searches for posts on 9GAG.

  See: https://9gag.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://9gag.com"

  @impl true
  def tags, do: ~w[social images memes]

  @impl true
  def about do
    %Searex.About{
      website: "https://9gag.com/",
      wikidata_id: "Q277421",
      official_api_documentation: nil,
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
      categories: ["social media"],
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

    query_params = URI.encode_query(%{"query" => query, "c" => offset})
    search_url = "#{@base_url}/v1/search-posts?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"data" => %{"posts" => posts}}) when is_list(posts) do
    Enum.map(posts, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(post) do
    thumbnail =
      if post["images"]["image700"]["height"] > 400 do
        get_in(post, ["images", "imageFbThumbnail", "url"])
      else
        get_in(post, ["images", "image700", "url"])
      end

    published_date = parse_timestamp(post["creationTs"])

    %SearchResult{
      url: post["url"],
      title: post["title"],
      content: post["description"] || "",
      thumbnail: thumbnail,
      published_date: published_date,
      engine: "9gag"
    }
  end

  defp parse_timestamp(nil), do: nil

  defp parse_timestamp(timestamp) when is_integer(timestamp) do
    DateTime.from_unix!(timestamp)
  end

  defp parse_timestamp(_), do: nil
end
