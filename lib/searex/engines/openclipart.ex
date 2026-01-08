defmodule Searex.Engines.Openclipart do
  @moduledoc """
  OpenClipArt image search engine implementation.
  Searches https://openclipart.org for vector images.
  """
  @behaviour Searex.Engine

  alias Searex.Results.Image

  @base_url "https://openclipart.org"

  @impl true
  def tags, do: ~w[images clipart vector]

  @impl true
  def about do
    %Searex.About{
      website: "https://openclipart.org/",
      wikidata_id: "Q979593",
      official_api_documentation: nil,
      use_official_api: false,
      require_api_key: false,
      results: "HTML"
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

    query_params = URI.encode_query(%{query: query, p: page})
    search_url = "#{@base_url}/search/?#{query_params}"

    case Req.get(search_url) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(body) do
    {:ok, document} = Floki.parse_document(body)

    document
    |> Floki.find("div.gallery > div.artwork")
    |> Enum.map(&parse_result/1)
  end

  defp parse_result(element) do
    url =
      element
      |> Floki.find("a")
      |> Floki.attribute("href")
      |> List.first()
      |> then(&"#{@base_url}#{&1}")

    title =
      element
      |> Floki.find("img")
      |> Floki.attribute("alt")
      |> List.first()
      |> clean_title()

    thumbnail =
      element
      |> Floki.find("img")
      |> Floki.attribute("src")
      |> List.first()
      |> then(&"#{@base_url}#{&1}")

    %Image{
      name: title,
      url: url,
      thumbnail: thumbnail,
      # OpenClipArt uses CC0 public domain
      licenses: ["CC0"],
      version: nil,
      published_date: nil,
      creators: nil,
      keywords: [],
      engine: "openclipart",
      height: nil,
      width: nil,
      nsfw: false,
      metadata: nil
    }
  end

  defp clean_title(nil), do: "Untitled"
  defp clean_title(title), do: String.trim(title)
end
