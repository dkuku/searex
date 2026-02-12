defmodule Searex.Engines.Bing do
  @moduledoc """
  Bing search engine.
  Microsoft's web search engine.

  See: https://www.bing.com
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @base_url "https://www.bing.com"

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    first = (page - 1) * 10 + 1

    query_params =
      if page > 1 do
        URI.encode_query(%{"q" => query, "pq" => query, "first" => first})
      else
        URI.encode_query(%{"q" => query, "pq" => query})
      end

    search_url = "#{@base_url}/search?#{query_params}"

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
        |> Floki.find("ol#b_results li.b_algo")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(element) do
    link = element |> Floki.find("h2 a") |> List.first()

    case link do
      nil ->
        nil

      _ ->
        href = link |> Floki.attribute("href") |> List.first() || ""
        title = link |> Floki.text() |> String.trim()
        content = element |> Floki.find("p") |> Floki.text() |> String.trim()

        url = decode_bing_url(href)

        if title == "" do
          nil
        else
          %SearchResult{
            url: url,
            title: title,
            content: content,
            engine: "bing"
          }
        end
    end
  end

  defp decode_bing_url(url) do
    if String.starts_with?(url, "https://www.bing.com/ck/a?") do
      case URI.parse(url) do
        %{query: query} when is_binary(query) ->
          params = URI.decode_query(query)

          case params["u"] do
            nil ->
              url

            u ->
              encoded = String.slice(u, 2..-1//1)
              padded = encoded <> String.duplicate("=", rem(4 - rem(String.length(encoded), 4), 4))

              case Base.url_decode64(padded) do
                {:ok, decoded} -> decoded
                _ -> url
              end
          end

        _ ->
          url
      end
    else
      url
    end
  end
end
