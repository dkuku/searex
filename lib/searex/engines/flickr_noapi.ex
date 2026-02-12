defmodule Searex.Engines.FlickrNoapi do
  @moduledoc """
  Flickr search engine (no API key required).
  Searches for photos on Flickr.

  See: https://www.flickr.com
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.Image

  @base_url "https://www.flickr.com"

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    safe = if params["safesearch"], do: "1", else: "3"

    query_params = URI.encode_query(%{"text" => query, "page" => page, "safe" => safe})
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
        |> Floki.find("div.photo-list-photo-view")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(element) do
    style = element |> Floki.attribute("style") |> List.first() || ""

    case Regex.run(~r/url\(([^)]+)\)/, style) do
      [_, img_url] ->
        img_src = String.replace(img_url, "_m.jpg", "_b.jpg")
        thumbnail = img_url

        link = element |> Floki.find("a") |> Floki.attribute("href") |> List.first()
        title = element |> Floki.attribute("title") |> List.first() || "Flickr Photo"

        %Image{
          name: title,
          url: "#{@base_url}#{link}",
          img_src: img_src,
          thumbnail: thumbnail,
          licenses: [],
          engine: "flickr"
        }

      _ ->
        nil
    end
  end
end
