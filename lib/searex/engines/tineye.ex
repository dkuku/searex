defmodule Searex.Engines.Tineye do
  @moduledoc """
  TinEye reverse image search engine.
  Searches for images using reverse image search.

  See: https://tineye.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://tineye.com"

  @impl true
  def tags, do: ~w[images reverse]

  @impl true
  def about do
    %Searex.About{
      website: "https://tineye.com/",
      wikidata_id: "Q2382170",
      official_api_documentation: "https://services.tineye.com/developers/tineyeapi",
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
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1

    query_params = URI.encode_query(%{"url" => query, "page" => page})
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
        |> Floki.find("div.match")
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
        title = element |> Floki.find("p.title") |> Floki.text() |> String.trim()
        thumbnail = element |> Floki.find("img") |> Floki.attribute("src") |> List.first()

        %SearchResult{
          url: href,
          title: if(title == "", do: "Image Match", else: title),
          content: "",
          thumbnail: thumbnail,
          engine: "tineye"
        }
    end
  end
end
