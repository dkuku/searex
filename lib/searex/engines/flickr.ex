defmodule Searex.Engines.Flickr do
  @moduledoc """
  Flickr image search engine.
  Searches for images on Flickr.

  See: https://www.flickr.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.Image

  @api_url "https://api.flickr.com/services/rest/"

  @impl true
  def tags, do: ~w[images photos]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.flickr.com",
      wikidata_id: "Q103204",
      official_api_documentation: "https://secure.flickr.com/services/api/flickr.photos.search.html",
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
      categories: ["images"],
      results_per_page: 15,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    api_key = params["api_key"] || Application.get_env(:searex, :flickr_api_key, "")

    query_params =
      URI.encode_query(%{
        "method" => "flickr.photos.search",
        "api_key" => api_key,
        "text" => query,
        "sort" => "relevance",
        "extras" => "description,owner_name,url_o,url_n,url_z",
        "per_page" => 15,
        "format" => "json",
        "nojsoncallback" => 1,
        "page" => page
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
  def response(%{"photos" => %{"photo" => photos}}) when is_list(photos) do
    photos |> Enum.map(&parse_result/1) |> Enum.reject(&is_nil/1)
  end

  def response(_), do: []

  defp parse_result(photo) do
    img_src = photo["url_o"] || photo["url_z"]
    thumbnail = photo["url_n"] || photo["url_z"] || img_src

    if img_src do
      %Image{
        name: photo["title"],
        url: "https://www.flickr.com/photos/#{photo["owner"]}/#{photo["id"]}",
        img_src: img_src,
        thumbnail: thumbnail,
        creators: [{photo["ownername"]}],
        engine: "flickr"
      }
    end
  end
end
