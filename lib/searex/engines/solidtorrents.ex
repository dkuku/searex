defmodule Searex.Engines.Solidtorrents do
  @moduledoc """
  SolidTorrents search engine.
  Searches for torrents on SolidTorrents.

  See: https://solidtorrents.to
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://solidtorrents.to"

  @impl true
  def tags, do: ~w[files torrents]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.solidtorrents.to/",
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
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    query_params = URI.encode_query(%{"q" => query, "page" => page})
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
        |> Floki.find("li.search-result")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(element) do
    torrent_link = element |> Floki.find("a.dl-torrent") |> Floki.attribute("href") |> List.first()
    magnet_link = element |> Floki.find("a.dl-magnet") |> Floki.attribute("href") |> List.first()

    if torrent_link && magnet_link do
      title = element |> Floki.find("h5.title") |> Floki.text() |> String.trim()
      url = element |> Floki.find("h5.title a") |> Floki.attribute("href") |> List.first() || ""
      category = element |> Floki.find("a.category") |> Floki.text() |> String.trim()

      stats = Floki.find(element, "div.stats div")
      filesize = stats |> Enum.at(1) |> extract_text()
      leeches = stats |> Enum.at(2) |> extract_text()
      seeds = stats |> Enum.at(3) |> extract_text()

      %SearchResult{
        url: @base_url <> url,
        title: title,
        content: "Category: #{category} | Size: #{filesize} | Seeds: #{seeds} | Leeches: #{leeches}",
        engine: "solidtorrents",
        metadata: magnet_link
      }
    end
  end

  defp extract_text(nil), do: ""
  defp extract_text(element), do: element |> Floki.text() |> String.trim()
end
