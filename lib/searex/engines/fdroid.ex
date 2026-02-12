defmodule Searex.Engines.FDroid do
  @moduledoc """
  F-Droid app repository search.
  Searches for free and open source Android applications.

  See: https://f-droid.org/
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @base_url "https://search.f-droid.org/"

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    params = [q: URI.encode(query), page: page, lang: ""]

    case Req.get(url: @base_url, params: params) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(body) when is_binary(body) do
    body
    |> LazyHTML.from_document()
    |> LazyHTML.query("a.package-header")
    |> Enum.map(&parse_result/1)
  end

  def response(%{body: body}), do: response(body)

  defp parse_result(element) do
    url = element |> LazyHTML.attribute("href") |> List.first()

    title =
      element
      |> LazyHTML.query("h4.package-name")
      |> LazyHTML.text()
      |> String.trim()

    summary =
      element
      |> LazyHTML.query("span.package-summary")
      |> LazyHTML.text()
      |> String.trim()

    license =
      element
      |> LazyHTML.query("span.package-license")
      |> LazyHTML.text()
      |> String.trim()

    thumbnail =
      element
      |> LazyHTML.query("img.package-icon")
      |> LazyHTML.attribute("src")
      |> List.first()

    content = "#{summary} - #{license}"

    %SearchResult{
      url: url,
      title: title,
      content: content,
      thumbnail: thumbnail,
      engine: "fdroid"
    }
  end
end
