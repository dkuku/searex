defmodule Searex.Engines.Goodreads do
  @moduledoc """
  Goodreads book search.
  Searches for books on Goodreads.

  See: https://www.goodreads.com
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @base_url "https://www.goodreads.com"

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
  def response(body) do
    {:ok, document} = Floki.parse_document(body)

    document
    |> Floki.find("table tr")
    |> Enum.reject(&(&1 == [] || &1 == nil))
    |> Enum.map(&parse_result/1)
    |> Enum.reject(&(&1.url == nil || &1.title == ""))
  end

  defp parse_result(element) do
    title_link = element |> Floki.find("a.bookTitle") |> List.first()

    url =
      title_link
      |> Floki.attribute("href")
      |> List.first()
      |> then(&"#{@base_url}#{&1}")

    title = title_link |> Floki.text() |> String.trim()

    author =
      element
      |> Floki.find("a.authorName")
      |> Floki.text()
      |> String.trim()

    thumbnail =
      element
      |> Floki.find("img.bookCover")
      |> Floki.attribute("src")
      |> List.first()

    info =
      element
      |> Floki.find("span.uitext")
      |> Floki.text()
      |> String.trim()

    content = "#{info} by #{author}"

    %SearchResult{
      url: url,
      title: title,
      content: content,
      thumbnail: thumbnail,
      engine: "goodreads",
      metadata: author
    }
  end
end
