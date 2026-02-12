defmodule Searex.Engines.Torznab do
  @moduledoc """
  Torznab API search engine.
  Searches torrent sites via Torznab API (Prowlarr/Jackett).

  See: https://torznab.github.io/spec-1.3-draft/index.html
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @impl true
  def request(query, params \\ %{}) do
    base_url = params["base_url"] || ""
    api_key = params["api_key"] || ""
    offset = ((params["pageno"] || 1) - 1) * 100

    query_params =
      URI.encode_query(%{
        "t" => "search",
        "q" => query,
        "apikey" => api_key,
        "offset" => offset
      })

    search_url = "#{base_url}?#{query_params}"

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
        |> Floki.find("item")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(item) do
    title = item |> Floki.find("title") |> Floki.text() |> String.trim()
    link = item |> Floki.find("link") |> Floki.text() |> String.trim()
    size = item |> Floki.find("size") |> Floki.text() |> String.trim()

    size_str = format_size(size)

    %SearchResult{
      url: link,
      title: title,
      content: "Size: #{size_str}",
      engine: "torznab"
    }
  end

  defp format_size(""), do: "Unknown"

  defp format_size(size_str) do
    case Integer.parse(size_str) do
      {bytes, _} when bytes >= 1_073_741_824 ->
        "#{Float.round(bytes / 1_073_741_824, 2)} GB"

      {bytes, _} when bytes >= 1_048_576 ->
        "#{Float.round(bytes / 1_048_576, 2)} MB"

      {bytes, _} when bytes >= 1024 ->
        "#{Float.round(bytes / 1024, 2)} KB"

      {bytes, _} ->
        "#{bytes} B"

      :error ->
        size_str
    end
  end
end
