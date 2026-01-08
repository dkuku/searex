defmodule Searex.Engines.Wikicommons do
  @moduledoc """
  Wikimedia Commons search engine.
  Searches for media files on Wikimedia Commons.

  See: https://commons.wikimedia.org
  """
  @behaviour Searex.Engine

  alias Searex.Results.Image

  @api_url "https://commons.wikimedia.org/w/api.php"

  @impl true
  def tags, do: ~w[images media files]

  @impl true
  def about do
    %Searex.About{
      website: "https://commons.wikimedia.org/",
      wikidata_id: "Q565",
      official_api_documentation: "https://commons.wikimedia.org/w/api.php",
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
    offset = (page - 1) * 20

    query_params =
      URI.encode_query(%{
        "action" => "query",
        "format" => "json",
        "generator" => "search",
        "gsrsearch" => "filetype:bitmap #{query}",
        "gsrlimit" => 20,
        "gsroffset" => offset,
        "prop" => "imageinfo",
        "iiprop" => "url|size|mime"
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
  def response(%{"query" => %{"pages" => pages}}) when is_map(pages) do
    pages
    |> Map.values()
    |> Enum.map(&parse_result/1)
    |> Enum.reject(&is_nil/1)
  end

  def response(_), do: []

  defp parse_result(page) do
    title = String.replace(page["title"], "File:", "")
    imageinfo = List.first(page["imageinfo"]) || %{}

    img_src = imageinfo["url"]

    if img_src do
      %Image{
        name: title,
        url: "https://commons.wikimedia.org/wiki/#{URI.encode(page["title"])}",
        img_src: img_src,
        thumbnail: img_src,
        licenses: ["CC"],
        engine: "wikicommons"
      }
    end
  end
end
