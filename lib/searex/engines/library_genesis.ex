defmodule Searex.Engines.LibraryGenesis do
  @moduledoc """
  Library Genesis search engine.
  Searches for books and academic papers.

  See: https://libgen.is
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://libgen.is"

  @impl true
  def tags, do: ~w[books science academic]

  @impl true
  def about do
    %Searex.About{
      website: "https://libgen.is/",
      wikidata_id: "Q22017206",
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
      categories: ["files"],
      results_per_page: 25,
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
        "req" => query,
        "lg_topic" => "libgen",
        "open" => 0,
        "view" => "simple",
        "res" => 25,
        "phrase" => 1,
        "column" => "def",
        "page" => page
      })

    search_url = "#{@base_url}/search.php?#{query_params}"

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
        |> Floki.find("table.c tr:not(:first-child)")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(row) do
    cells = Floki.find(row, "td")

    if length(cells) >= 10 do
      title_cell = Enum.at(cells, 2)
      author_cell = Enum.at(cells, 1)

      link = title_cell |> Floki.find("a") |> List.first()

      case link do
        nil ->
          nil

        _ ->
          href = link |> Floki.attribute("href") |> List.first() || ""
          title = link |> Floki.text() |> String.trim()
          author = author_cell |> Floki.text() |> String.trim()

          url = if String.starts_with?(href, "http"), do: href, else: @base_url <> "/" <> href

          %SearchResult{
            url: url,
            title: title,
            content: "Author: #{author}",
            engine: "library_genesis"
          }
      end
    end
  end
end
