defmodule Searex.Engines.Svgrepo do
  @moduledoc """
  Svgrepo icon and SVG search engine implementation.
  Searches https://www.svgrepo.com for SVG icons and images.
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.Image

  @base_url "https://www.svgrepo.com"

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    encoded_query = URI.encode_www_form(query)
    search_url = "#{@base_url}/vectors/#{encoded_query}/#{page}/"

    case Req.get(search_url) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(body) do
    doc = LazyHTML.from_document(body)

    doc
    |> LazyHTML.query("div.style_nodeListing__7Nmro > div")
    |> Enum.map(&parse_result/1)
  end

  defp parse_result(element) do
    link_element =
      element
      |> LazyHTML.query("a")
      |> Enum.to_list()
      |> List.first()

    url =
      case LazyHTML.attribute(link_element, "href") do
        [href | _] -> "#{@base_url}#{href}"
        [] -> nil
      end

    title =
      case LazyHTML.attribute(link_element, "title") do
        [title | _] -> clean_title(title)
        [] -> "Untitled"
      end

    img_element =
      element
      |> LazyHTML.query("img")
      |> Enum.to_list()
      |> List.first()

    thumbnail =
      case LazyHTML.attribute(img_element, "src") do
        [src | _] -> src
        [] -> nil
      end

    %Image{
      name: title,
      url: url,
      thumbnail: thumbnail,
      licenses: [],
      version: nil,
      published_date: nil,
      creators: nil,
      keywords: [],
      engine: "svgrepo",
      height: nil,
      width: nil,
      nsfw: false,
      metadata: nil
    }
  end

  defp clean_title(nil), do: "Untitled"

  defp clean_title(title) do
    title
    |> String.replace(" SVG File", "")
    |> String.replace("Show ", "")
    |> String.trim()
  end
end
