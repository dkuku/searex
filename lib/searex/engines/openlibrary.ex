defmodule Searex.Engines.Openlibrary do
  @moduledoc """
  Open Library search engine.
  Searches for books on Open Library.

  See: https://openlibrary.org
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://openlibrary.org"

  @impl true
  def tags, do: ~w[books literature]

  @impl true
  def about do
    %Searex.About{
      website: "https://openlibrary.org",
      wikidata_id: "Q1201876",
      official_api_documentation: "https://openlibrary.org/developers/api",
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
      categories: ["books"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1

    query_params =
      URI.encode_query(%{
        "q" => query,
        "page" => page,
        "limit" => 20
      })

    search_url = "#{@base_url}/search.json?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"docs" => docs}) when is_list(docs) do
    Enum.map(docs, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(doc) do
    key = doc["key"]
    title = doc["title"] || "Untitled"
    authors = Enum.join(doc["author_name"] || [], ", ")
    first_publish_year = doc["first_publish_year"]
    cover_id = doc["cover_i"]

    thumbnail =
      if cover_id do
        "https://covers.openlibrary.org/b/id/#{cover_id}-M.jpg"
      end

    content_parts = [
      if(authors != "", do: "by #{authors}"),
      if(first_publish_year, do: "(#{first_publish_year})")
    ]

    content = content_parts |> Enum.reject(&is_nil/1) |> Enum.join(" ")

    %SearchResult{
      url: "#{@base_url}#{key}",
      title: title,
      content: content,
      thumbnail: thumbnail,
      author: authors,
      engine: "openlibrary"
    }
  end
end
