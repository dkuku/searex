defmodule Searex.Engines.Deezer do
  @moduledoc """
  Deezer music search.
  Searches for music tracks on Deezer.

  See: https://deezer.com
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @api_url "https://api.deezer.com/search"
  @iframe_base "https://www.deezer.com/plugins/player?type=tracks&id="

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    offset = (page - 1) * 25

    query_params = URI.encode_query(%{"q" => query, "index" => offset})
    search_url = "#{@api_url}?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200, body: body}} ->
        {:ok, %{body: body, status: 200, request_url: search_url}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"data" => data}) do
    data
    |> Enum.filter(&(&1["type"] == "track"))
    |> Enum.map(&format_result/1)
  end

  def response(_), do: []

  defp format_result(result) do
    url = result["link"]
    url = if String.starts_with?(url, "http://"), do: "https" <> String.slice(url, 4..-1//1), else: url

    content = "#{result["artist"]["name"]} - #{result["album"]["title"]} - #{result["title"]}"
    iframe_src = "#{@iframe_base}#{result["id"]}"

    %SearchResult{
      url: url,
      title: result["title"],
      content: content,
      engine: "deezer",
      metadata: iframe_src
    }
  end
end
