defmodule Searex.Engines.Ebay do
  @moduledoc """
  eBay product search engine.
  Searches for products on eBay.

  See: https://www.ebay.com
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @base_url "https://www.ebay.com"

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1

    query_params = URI.encode_query(%{"_nkw" => query, "_pgn" => page})
    search_url = "#{@base_url}/sch/i.html?#{query_params}"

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
        |> Floki.find("li.s-item")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(element) do
    link = element |> Floki.find("a.s-item__link") |> List.first()

    case link do
      nil ->
        nil

      _ ->
        href = link |> Floki.attribute("href") |> List.first() || ""
        title = element |> Floki.find("h3.s-item__title, div.s-item__title span") |> Floki.text() |> String.trim()
        price = element |> Floki.find("span.s-item__price") |> Floki.text() |> String.trim()
        thumbnail = element |> Floki.find("img.s-item__image-img") |> Floki.attribute("src") |> List.first()
        shipping = element |> Floki.find("span.s-item__shipping") |> Floki.text() |> String.trim()

        if title == "" do
          nil
        else
          %SearchResult{
            url: href,
            title: title,
            content: "Price: #{price} | #{shipping}",
            thumbnail: thumbnail,
            engine: "ebay"
          }
        end
    end
  end
end
