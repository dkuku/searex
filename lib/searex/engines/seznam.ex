defmodule Searex.Engines.Seznam do
  @moduledoc """
  Seznam search engine.
  Czech search engine.

  See: https://www.seznam.cz
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @base_url "https://search.seznam.cz"

  @impl true
  def request(query, _params \\ %{}) do
    query_params = URI.encode_query(%{"q" => query})
    search_url = "#{@base_url}/?#{query_params}"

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
        |> Floki.find("div.f2c528")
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
        content = element |> Floki.find("div.c8774a, div.e69e8d") |> Floki.text() |> String.trim()

        %SearchResult{
          url: href,
          title: title,
          content: content,
          engine: "seznam"
        }
    end
  end
end
