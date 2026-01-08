defmodule Searex.Engines.Nyaa do
  @moduledoc """
  Nyaa torrent search engine.
  Searches for anime torrents on Nyaa.

  See: https://nyaa.si
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://nyaa.si"

  @impl true
  def tags, do: ~w[files torrents anime]

  @impl true
  def about do
    %Searex.About{
      website: "https://nyaa.si/",
      wikidata_id: nil,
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
      results_per_page: 75,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    query_params = URI.encode_query(%{"q" => query, "p" => page})
    search_url = "#{@base_url}/?#{query_params}"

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
        |> Floki.find("table.torrent-list tr:not(:first-child)")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(row) do
    cells = Floki.find(row, "td")

    if length(cells) >= 7 do
      category = cells |> Enum.at(0) |> Floki.find("a") |> Floki.attribute("title") |> List.first()
      title_link = cells |> Enum.at(1) |> Floki.find("a:last-child")
      title = title_link |> Floki.text() |> String.trim()
      href = title_link |> Floki.attribute("href") |> List.first() || ""

      links = cells |> Enum.at(2) |> Floki.find("a")

      magnet =
        Enum.find(links, fn l -> String.contains?(l |> Floki.attribute("href") |> List.first() || "", "magnet") end)

      magnet_link = if magnet, do: magnet |> Floki.attribute("href") |> List.first()

      filesize = cells |> Enum.at(3) |> Floki.text() |> String.trim()
      seeds = cells |> Enum.at(5) |> Floki.text() |> String.trim()
      leeches = cells |> Enum.at(6) |> Floki.text() |> String.trim()

      %SearchResult{
        url: @base_url <> href,
        title: title,
        content: "Category: #{category} | Size: #{filesize} | Seeds: #{seeds} | Leeches: #{leeches}",
        engine: "nyaa",
        metadata: magnet_link
      }
    end
  end
end
