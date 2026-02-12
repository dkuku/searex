defmodule Searex.Engines.Openrepos do
  @moduledoc """
  OpenRepos search engine.
  Searches for Sailfish OS applications on OpenRepos.

  See: https://openrepos.net
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @base_url "https://openrepos.net"

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 0

    query_params = URI.encode_query(%{"search_api_fulltext" => query, "page" => page})
    search_url = "#{@base_url}/search/node?#{query_params}"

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
    link = element |> Floki.find("h3 a") |> List.first()

    case link do
      nil ->
        nil

      _ ->
        href = link |> Floki.attribute("href") |> List.first() || ""
        title = link |> Floki.text() |> String.trim()
        content = element |> Floki.find("p") |> Floki.text() |> String.trim()

        url = if String.starts_with?(href, "http"), do: href, else: @base_url <> href

        %SearchResult{
          url: url,
          title: title,
          content: content,
          engine: "openrepos"
        }
    end
  end
end
