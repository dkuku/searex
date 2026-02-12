defmodule Searex.Engines.X337 do
  @moduledoc """
  1337x torrent search engine.
  Searches for torrents on 1337x.to

  See: https://1337x.to/
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @base_url "https://1337x.to/"

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    search_url = "#{@base_url}search/#{URI.encode(query)}/#{page}/"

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
    |> Floki.find("table.table-list tbody tr")
    |> Enum.map(&parse_result/1)
  end

  defp parse_result(element) do
    name_cell = element |> Floki.find("td.name a:nth-child(2)") |> List.first()

    url =
      name_cell
      |> Floki.attribute("href")
      |> List.first()
      |> then(&"#{@base_url}#{&1}")

    title = Floki.text(name_cell)

    seeders =
      element
      |> Floki.find("td.seeds")
      |> Floki.text()
      |> String.trim()

    leechers =
      element
      |> Floki.find("td.leeches")
      |> Floki.text()
      |> String.trim()

    size =
      element
      |> Floki.find("td.size")
      |> Floki.text()
      |> String.trim()

    content = "Seeders: #{seeders} | Leechers: #{leechers} | Size: #{size}"

    %SearchResult{
      url: url,
      title: title,
      content: content,
      engine: "1337x",
      metadata: "S:#{seeders} L:#{leechers}"
    }
  end
end
