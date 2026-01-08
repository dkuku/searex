defmodule Searex.Engines.Wallhaven do
  @moduledoc """
  Wallhaven wallpaper search engine.
  Searches for wallpapers on Wallhaven.

  See: https://wallhaven.cc
  """
  @behaviour Searex.Engine

  alias Searex.Results.Image

  #  @base_url "https://wallhaven.cc"
  @api_url "https://wallhaven.cc/api/v1"

  @impl true
  def tags, do: ~w[images wallpapers]

  @impl true
  def about do
    %Searex.About{
      website: "https://wallhaven.cc/",
      wikidata_id: nil,
      official_api_documentation: "https://wallhaven.cc/help/api",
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
      results_per_page: 24,
      safesearch: true,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    purity = if params["safesearch"], do: "100", else: "110"

    params = [q: URI.encode(query), page: page, purity: purity]

    search_url = "#{@api_url}/search"

    case Req.get(search_url, params: params, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"data" => data}) when is_list(data) do
    Enum.map(data, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(item) do
    %Image{
      name: item["id"],
      url: item["url"],
      img_src: item["path"],
      thumbnail: item["thumbs"]["small"],
      width: item["dimension_x"],
      height: item["dimension_y"],
      licenses: [],
      engine: "wallhaven",
      metadata: "#{item["resolution"]} | #{item["file_size"]} bytes"
    }
  end
end
