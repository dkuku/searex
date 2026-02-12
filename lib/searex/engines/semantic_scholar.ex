defmodule Searex.Engines.SemanticScholar do
  @moduledoc """
  Semantic Scholar search engine.
  Searches for scientific papers on Semantic Scholar.

  See: https://www.semanticscholar.org
  """
  @behaviour Searex.Engine.Custom

  alias Searex.Results.SearchResult

  @api_url "https://api.semanticscholar.org/graph/v1"

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    offset = (page - 1) * 10

    query_params =
      URI.encode_query(%{
        "query" => query,
        "offset" => offset,
        "limit" => 10,
        "fields" => "title,abstract,url,authors,year,citationCount"
      })

    search_url = "#{@api_url}/paper/search?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"data" => papers}) when is_list(papers) do
    Enum.map(papers, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(paper) do
    authors = Enum.map_join(paper["authors"] || [], ", ", & &1["name"])

    year = paper["year"]
    citations = paper["citationCount"]

    content_parts = [
      paper["abstract"],
      if(year, do: "Year: #{year}"),
      if(citations, do: "Citations: #{citations}")
    ]

    content =
      content_parts
      |> Enum.reject(&is_nil/1)
      |> Enum.join(" | ")
      |> String.slice(0, 500)

    %SearchResult{
      url: paper["url"],
      title: paper["title"],
      content: content,
      author: authors,
      engine: "semantic_scholar"
    }
  end
end
