defmodule Searex.Engines.Ahmia do
  @moduledoc """
  Ahmia search engine.
  Searches for onion sites via Ahmia.

  See: https://ahmia.fi
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @base_url "https://ahmia.fi"

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    safesearch = if params["safesearch"], do: "true", else: "false"

    query_params = URI.encode_query(%{"q" => query, "p" => page - 1, "d" => safesearch})
    search_url = "#{@base_url}/search/?#{query_params}"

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
        |> Floki.find("li.result")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(element) do
    link = element |> Floki.find("h4 a") |> List.first()

    case link do
      nil ->
        nil

      _ ->
        href = link |> Floki.attribute("href") |> List.first() || ""
        title = link |> Floki.text() |> String.trim()
        content = element |> Floki.find("p") |> Floki.text() |> String.trim()
        cite = element |> Floki.find("cite") |> Floki.text() |> String.trim()

        %SearchResult{
          url: href,
          title: title,
          content: content,
          engine: "ahmia",
          metadata: cite
        }
    end
  end
end
