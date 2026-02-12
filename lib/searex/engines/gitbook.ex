defmodule Searex.Engines.Gitbook do
  @moduledoc """
  GitBook documentation search engine.
  Searches for documentation on GitBook.

  See: https://www.gitbook.com
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @base_url "https://www.gitbook.com"

  @impl true
  def request(query, _params \\ %{}) do
    search_url = "#{@base_url}/search?q=#{URI.encode(query)}"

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
        |> Floki.find("div.search-result")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(element) do
    link = element |> Floki.find("a") |> List.first()

    case link do
      nil ->
        nil

      _ ->
        href = link |> Floki.attribute("href") |> List.first() || ""
        title = element |> Floki.find("h3, h2") |> Floki.text() |> String.trim()
        content = element |> Floki.find("p") |> Floki.text() |> String.trim()

        url = if String.starts_with?(href, "http"), do: href, else: @base_url <> href

        %SearchResult{
          url: url,
          title: title,
          content: content,
          engine: "gitbook"
        }
    end
  end
end
