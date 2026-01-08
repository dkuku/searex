defmodule Searex.Engines.Pixabay do
  @moduledoc """
  Pixabay image search engine.
  Searches for free images on Pixabay.

  See: https://pixabay.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.Image

  @base_url "https://pixabay.com"

  @impl true
  def tags, do: ~w[images photos]

  @impl true
  def about do
    %Searex.About{
      website: "https://pixabay.com/",
      wikidata_id: "Q6584709",
      official_api_documentation: "https://pixabay.com/api/docs/",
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
      results_per_page: 20,
      safesearch: true,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    api_key = params["api_key"] || Application.get_env(:searex, :pixabay_api_key, "")
    safesearch = if params["safesearch"], do: "true", else: "false"

    query_params =
      URI.encode_query(%{
        "key" => api_key,
        "q" => query,
        "page" => page,
        "per_page" => 20,
        "safesearch" => safesearch
      })

    search_url = "#{@base_url}/api/?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"hits" => hits}) when is_list(hits) do
    Enum.map(hits, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(item) do
    %Image{
      name: item["tags"] || "Untitled",
      url: item["pageURL"],
      img_src: item["largeImageURL"],
      thumbnail: item["previewURL"],
      width: item["imageWidth"],
      height: item["imageHeight"],
      licenses: ["Pixabay License"],
      engine: "pixabay",
      metadata: "Views: #{item["views"]} | Downloads: #{item["downloads"]}"
    }
  end
end
