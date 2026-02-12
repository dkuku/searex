defmodule Searex.Engines.Ask do
  @moduledoc """
  Ask.com search engine.
  General web search engine.

  See: https://www.ask.com
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @base_url "https://www.ask.com"

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1

    query_params = URI.encode_query(%{"q" => query, "page" => page})
    search_url = "#{@base_url}/web?#{query_params}"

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
        |> Floki.find("div.PartialSearchResults-item")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(element) do
    link = element |> Floki.find("a.PartialSearchResults-item-title-link") |> List.first()

    case link do
      nil ->
        nil

      _ ->
        href = link |> Floki.attribute("href") |> List.first() || ""
        title = link |> Floki.text() |> String.trim()
        content = element |> Floki.find("p.PartialSearchResults-item-abstract") |> Floki.text() |> String.trim()

        if title == "" do
          nil
        else
          %SearchResult{
            url: href,
            title: title,
            content: content,
            engine: "ask"
          }
        end
    end
  end
end
