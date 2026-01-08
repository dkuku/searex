defmodule Searex.Engines.Deviantart do
  @moduledoc """
  DeviantArt image search engine.
  Searches for artwork on DeviantArt.

  See: https://www.deviantart.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.Image

  @base_url "https://www.deviantart.com"

  @impl true
  def tags, do: ~w[images art]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.deviantart.com/",
      wikidata_id: "Q46523",
      official_api_documentation: "https://www.deviantart.com/developers/",
      use_official_api: false,
      require_api_key: false,
      results: "HTML"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: true,
      time_range_support: false,
      categories: ["images"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, _params \\ %{}) do
    query_params = URI.encode_query(%{"q" => query})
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
        |> Floki.find("div._2pZkk div div a")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(element) do
    url = element |> Floki.attribute("href") |> List.first()
    title = element |> Floki.attribute("aria-label") |> List.first()
    thumbnail = element |> Floki.find("div img") |> Floki.attribute("src") |> List.first()
    srcset = element |> Floki.find("div img") |> Floki.attribute("srcset") |> List.first()

    img_src = parse_srcset(srcset)

    if url && thumbnail do
      %Image{
        name: title || "Untitled",
        url: url,
        img_src: img_src,
        thumbnail: thumbnail,
        licenses: [],
        engine: "deviantart"
      }
    end
  end

  defp parse_srcset(nil), do: nil

  defp parse_srcset(srcset) do
    case String.split(srcset, " ") do
      [url | _] ->
        uri = URI.parse(url)
        path = (uri.path || "") |> String.split("/v1") |> List.first()
        URI.to_string(%{uri | path: path})

      _ ->
        nil
    end
  end
end
