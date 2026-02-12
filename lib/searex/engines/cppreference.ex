defmodule Searex.Engines.Cppreference do
  @moduledoc """
  C++ Reference search engine.
  Searches for C++ documentation on cppreference.com.

  See: https://en.cppreference.com
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @base_url "https://en.cppreference.com"

  @impl true
  def request(query, _params \\ %{}) do
    search_url = "#{@base_url}/mwiki/index.php?title=Special%3ASearch&search=#{URI.encode(query)}"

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
        |> Floki.find("div.mw-search-result-heading")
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
        title = link |> Floki.text() |> String.trim()

        %SearchResult{
          url: @base_url <> href,
          title: title,
          content: "",
          engine: "cppreference"
        }
    end
  end
end
