defmodule Searex.Engines.Rottentomatoes do
  @moduledoc """
  Rotten Tomatoes movie search.
  Searches for movies and reviews on Rotten Tomatoes.

  See: https://www.rottentomatoes.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://www.rottentomatoes.com"

  @impl true
  def tags, do: ~w[movies film reviews]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.rottentomatoes.com/",
      wikidata_id: "Q105584",
      official_api_documentation: nil,
      use_official_api: false,
      require_api_key: false,
      results: "HTML"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: false,
      time_range_support: false,
      categories: ["movies"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 1
    }
  end

  @impl true
  def request(query, _params \\ %{}) do
    search_url = "#{@base_url}/search?search=#{URI.encode_www_form(query)}"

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
    |> Floki.find("search-page-media-row")
    |> Enum.map(&parse_result/1)
  end

  defp parse_result(element) do
    title =
      element
      |> Floki.find("a img")
      |> Floki.attribute("alt")
      |> List.first()
      |> Kernel.||("")

    url =
      element
      |> Floki.find("a")
      |> Floki.attribute("href")
      |> List.first()
      |> then(&"#{@base_url}#{&1}")

    thumbnail =
      element
      |> Floki.find("a img")
      |> Floki.attribute("src")
      |> List.first()

    release_year = element |> Floki.attribute("releaseyear") |> List.first()
    score = element |> Floki.attribute("tomatometerscore") |> List.first()
    cast = element |> Floki.attribute("cast") |> List.first()

    content_parts =
      []
      |> then(&if release_year, do: ["From #{release_year}" | &1], else: &1)
      |> then(&if score, do: ["Score: #{score}" | &1], else: &1)
      |> then(&if cast, do: ["Starring #{cast}" | &1], else: &1)
      |> Enum.reverse()

    content = Enum.join(content_parts, ", ")

    %SearchResult{
      url: url,
      title: title,
      content: content,
      thumbnail: thumbnail,
      engine: "rottentomatoes"
    }
  end
end
