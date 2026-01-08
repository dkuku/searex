defmodule Searex.Engines.Frinkiac do
  @moduledoc """
  Frinkiac meme image search.
  Searches for TV show screenshot memes.

  See: https://frinkiac.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.Image

  @base_url "https://frinkiac.com"

  @impl true
  def tags, do: ~w[images memes tv]

  @impl true
  def about do
    %Searex.About{
      website: "https://frinkiac.com",
      wikidata_id: "Q24882614",
      official_api_documentation: nil,
      use_official_api: false,
      require_api_key: false,
      results: "JSON"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: false,
      time_range_support: false,
      categories: ["images"],
      results_per_page: 10,
      safesearch: false,
      language_support: false,
      max_page: 1
    }
  end

  @impl true
  def request(query, _params \\ %{}) do
    query_params = URI.encode_query(%{"q" => query})
    search_url = "#{@base_url}/api/search?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200, body: body}} ->
        {:ok, %{body: body, status: 200, request_url: search_url}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(results) when is_list(results) do
    Enum.map(results, &format_result/1)
  end

  def response(_), do: []

  defp format_result(result) do
    episode = result["Episode"]
    timestamp = result["Timestamp"]

    query_params = URI.encode_query(%{"p" => "caption", "e" => episode, "t" => timestamp})
    url = "#{@base_url}/?#{query_params}"

    thumbnail = "#{@base_url}/img/#{episode}/#{timestamp}/medium.jpg"
    image_src = "#{@base_url}/img/#{episode}/#{timestamp}.jpg"

    %Image{
      name: episode,
      url: url,
      thumbnail: thumbnail,
      licenses: [],
      version: nil,
      published_date: nil,
      creators: nil,
      keywords: [],
      engine: "frinkiac",
      height: nil,
      width: nil,
      nsfw: false,
      metadata: image_src
    }
  end
end
