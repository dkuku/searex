defmodule Searex.Engines.GoogleScholar do
  @moduledoc """
  Google Scholar search engine.
  Searches for academic papers and publications.

  See: https://scholar.google.com
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @base_url "https://scholar.google.com"

  @impl true
  def tags, do: ~w[science academic papers]

  @impl true
  def about do
    %Searex.About{
      website: "https://scholar.google.com",
      wikidata_id: "Q494817",
      official_api_documentation: "https://developers.google.com/custom-search",
      use_official_api: false,
      require_api_key: false,
      results: "HTML"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: true,
      time_range_support: true,
      categories: ["science"],
      results_per_page: 10,
      safesearch: false,
      language_support: true,
      max_page: 50
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    start = (page - 1) * 10

    query_params =
      URI.encode_query(%{
        "q" => query,
        "start" => start,
        "as_sdt" => "2007",
        "as_vis" => "0"
      })

    search_url = "#{@base_url}/scholar?#{query_params}"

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
        |> Floki.find("div[data-rp]")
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
        content = element |> Floki.find("div.gs_rs") |> Floki.text() |> String.trim()
        authors = element |> Floki.find("div.gs_a") |> Floki.text() |> String.trim()

        %SearchResult{
          url: href,
          title: title,
          content: "#{authors}\n#{content}",
          engine: "google_scholar"
        }
    end
  end
end
