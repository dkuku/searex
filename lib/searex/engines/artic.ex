defmodule Searex.Engines.Artic do
  @moduledoc """
  Art Institute of Chicago search.
  Searches for artworks from the Art Institute collection.

  See: https://www.artic.edu
  """
  @behaviour Searex.Engine

  alias Searex.Results.Image

  @search_api "https://api.artic.edu/api/v1/artworks/search"
  @image_api "https://www.artic.edu/iiif/2/"

  @impl true
  def tags, do: ~w[images art museum]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.artic.edu",
      wikidata_id: "Q239303",
      official_api_documentation: "http://api.artic.edu/docs/",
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
      categories: ["images"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    fields = "id,title,artist_display,medium_display,image_id,date_display,dimensions,artist_titles"

    query_params =
      URI.encode_query(%{
        "q" => query,
        "page" => page,
        "fields" => fields,
        "limit" => 20
      })

    search_url = "#{@search_api}?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200, body: body}} ->
        {:ok, %{body: body, status: 200, request_url: search_url}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"data" => data}) do
    data
    |> Enum.filter(&(&1["image_id"] != nil))
    |> Enum.map(&format_result/1)
  end

  def response(_), do: []

  defp format_result(result) do
    image_id = result["image_id"]
    image_url = "#{@image_api}#{image_id}/full/843,/0/default.jpg"

    _title = "#{result["title"]} (#{result["date_display"]}) // #{result["artist_display"]}"
    content = "#{result["medium_display"]} // #{result["dimensions"]}"
    author = Enum.join(result["artist_titles"] || [], ", ")

    %Image{
      name: result["title"] || "Untitled",
      url: "https://artic.edu/artworks/#{result["id"]}",
      thumbnail: image_url,
      licenses: [],
      version: nil,
      published_date: nil,
      creators: [{author, nil}],
      keywords: result["artist_titles"] || [],
      engine: "artic",
      height: nil,
      width: nil,
      nsfw: false,
      metadata: content
    }
  end
end
