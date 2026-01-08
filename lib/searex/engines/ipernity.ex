defmodule Searex.Engines.Ipernity do
  @moduledoc """
  Ipernity image search engine.
  Searches for images on Ipernity.

  See: https://www.ipernity.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.Image

  @base_url "https://www.ipernity.com"

  @impl true
  def tags, do: ~w[images photos]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.ipernity.com",
      wikidata_id: nil,
      official_api_documentation: "https://www.ipernity.com/help/api",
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
      results_per_page: 10,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1

    search_url = "#{@base_url}/search/photo/@/page:#{page}:10?q=#{URI.encode(query)}"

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
        |> Floki.find("a[href^=\"/doc\"] img")
        |> Enum.map(&parse_result/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  def response(_), do: []

  defp parse_result(img) do
    src = img |> Floki.attribute("src") |> List.first() || ""
    alt = img |> Floki.attribute("alt") |> List.first() || ""

    %Image{
      name: alt,
      url: @base_url,
      img_src: String.replace(src, "240.jpg", "640.jpg"),
      thumbnail: src,
      engine: "ipernity"
    }
  end
end
