defmodule Searex.Engines.Imdb do
  @moduledoc """
  IMDb search engine.
  Searches for movies and TV shows on IMDb.

  See: https://www.imdb.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://www.imdb.com"

  @impl true
  def tags, do: ~w[movies tv entertainment]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.imdb.com",
      wikidata_id: "Q37312",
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
    query_params = URI.encode_query(%{"q" => query})
    search_url = "#{@base_url}/find/?#{query_params}"

    case Req.get(search_url) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(body) when is_binary(body) do
    case Floki.parse_document(body) do
      {:ok, document} ->
        document
        |> Floki.find("section.ipc-page-section a.ipc-metadata-list-summary-item__t")
        |> Enum.map(&parse_result/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(element) do
    href = element |> Floki.attribute("href") |> List.first() || ""
    title = element |> Floki.text() |> String.trim()

    url =
      if String.starts_with?(href, "/") do
        @base_url <> href
      else
        href
      end

    %SearchResult{
      url: url,
      title: title,
      content: "",
      engine: "imdb"
    }
  end
end
