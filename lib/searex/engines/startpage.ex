defmodule Searex.Engines.Startpage do
  @moduledoc """
  Startpage search engine.
  A privacy-focused search engine that uses Google results.

  See: https://www.startpage.com
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @base_url "https://www.startpage.com"

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1

    query_params =
      URI.encode_query(%{
        "query" => query,
        "page" => page,
        "cat" => "web"
      })

    search_url = "#{@base_url}/sp/search?#{query_params}"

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
        |> Floki.find("div.w-gl__result")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(element) do
    link = element |> Floki.find("a.w-gl__result-url") |> List.first()

    case link do
      nil ->
        nil

      _ ->
        href = link |> Floki.attribute("href") |> List.first() || ""
        title = element |> Floki.find("h3") |> Floki.text() |> String.trim()
        content = element |> Floki.find("p.w-gl__description") |> Floki.text() |> String.trim()

        if title == "" do
          nil
        else
          %SearchResult{
            url: href,
            title: title,
            content: content,
            engine: "startpage"
          }
        end
    end
  end
end
