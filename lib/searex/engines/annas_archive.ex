defmodule Searex.Engines.AnnasArchive do
  @moduledoc """
  Anna's Archive search engine.
  Searches for books and documents on Anna's Archive.

  See: https://annas-archive.org
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://annas-archive.org"

  @impl true
  def tags, do: ~w[books files ebooks]

  @impl true
  def about do
    %Searex.About{
      website: "https://annas-archive.org/",
      wikidata_id: "Q115288326",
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
      categories: ["files", "books"],
      results_per_page: 20,
      safesearch: false,
      language_support: true,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    language = params["language"] || ""

    query_params = URI.encode_query(%{"q" => query, "page" => page, "lang" => language})
    search_url = "#{@base_url}/search?#{query_params}"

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
        |> Floki.find("main div.js-aarecord-list-outer > div")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(element) do
    link = element |> Floki.find("a") |> Floki.attribute("href") |> List.first()

    case link do
      nil ->
        nil

      _ ->
        title = element |> Floki.find("a[href^='/md5']") |> Floki.text() |> String.trim()
        content = element |> Floki.find("div.relative") |> Floki.text() |> String.trim()
        thumbnail = element |> Floki.find("img") |> Floki.attribute("src") |> List.first()

        %SearchResult{
          url: @base_url <> link,
          title: title,
          content: content,
          thumbnail: thumbnail,
          engine: "annas_archive"
        }
    end
  end
end
