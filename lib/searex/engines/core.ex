defmodule Searex.Engines.Core do
  @moduledoc """
  CORE search engine.
  Searches for open access research papers on CORE.

  See: https://core.ac.uk
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @api_url "https://api.core.ac.uk/v3"

  @impl true
  def tags, do: ~w[science publications scholarly]

  @impl true
  def about do
    %Searex.About{
      website: "https://core.ac.uk/",
      wikidata_id: "Q22661180",
      official_api_documentation: "https://core.ac.uk/documentation/api",
      use_official_api: true,
      require_api_key: true,
      results: "JSON"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: true,
      time_range_support: false,
      categories: ["science"],
      results_per_page: 10,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    api_key = params["api_key"] || Application.get_env(:searex, :core_api_key, "")

    query_params =
      URI.encode_query(%{
        "q" => query,
        "page" => page,
        "pageSize" => 10
      })

    search_url = "#{@api_url}/search/works?#{query_params}"

    headers = [
      {"accept", "application/json"},
      {"Authorization", "Bearer #{api_key}"}
    ]

    case Req.get(search_url, headers: headers) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"results" => results}) when is_list(results) do
    Enum.map(results, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(paper) do
    authors = Enum.map_join(paper["authors"] || [], ", ", & &1["name"])

    year = paper["yearPublished"]

    content_parts = [
      paper["abstract"],
      if(year, do: "Year: #{year}")
    ]

    content =
      content_parts
      |> Enum.reject(&is_nil/1)
      |> Enum.join(" | ")
      |> String.slice(0, 500)

    %SearchResult{
      url: paper["downloadUrl"] || List.first(paper["sourceFulltextUrls"]),
      title: paper["title"],
      content: content,
      author: authors,
      engine: "core"
    }
  end
end
