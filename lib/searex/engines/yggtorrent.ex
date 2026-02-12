defmodule Searex.Engines.Yggtorrent do
  @moduledoc """
  YggTorrent French torrent search engine.
  Searches for torrents on YggTorrent.

  See: https://www.yggtorrent.si
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @base_url "https://www.yggtorrent.si"

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1

    query_params = URI.encode_query(%{"q" => query, "page" => page})
    search_url = "#{@base_url}/engine/search?#{query_params}"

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
        |> Floki.find("table.table tbody tr")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(row) do
    link = row |> Floki.find("a.torrent-name") |> List.first()

    case link do
      nil ->
        nil

      _ ->
        href = link |> Floki.attribute("href") |> List.first() || ""
        title = link |> Floki.text() |> String.trim()

        url = if String.starts_with?(href, "http"), do: href, else: @base_url <> href

        %SearchResult{
          url: url,
          title: title,
          content: "",
          engine: "yggtorrent"
        }
    end
  end
end
