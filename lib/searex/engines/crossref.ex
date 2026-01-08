defmodule Searex.Engines.Crossref do
  @moduledoc """
  Crossref search engine.
  Searches for scholarly articles via Crossref API.

  See: https://www.crossref.org
  """
  @behaviour Searex.Engine

  alias Searex.Results.SearchResult

  @api_url "https://api.crossref.org/works"

  @impl true
  def tags, do: ~w[science publications scholarly]

  @impl true
  def about do
    %Searex.About{
      website: "https://www.crossref.org/",
      wikidata_id: "Q5765494",
      official_api_documentation: "https://api.crossref.org",
      use_official_api: true,
      require_api_key: false,
      results: "JSON"
    }
  end

  @impl true
  def config do
    %Searex.Config{
      paging: true,
      time_range_support: false,
      categories: ["science"],
      results_per_page: 20,
      safesearch: false,
      language_support: false,
      max_page: 10
    }
  end

  @impl true
  def request(query, params \\ %{}) do
    page = params["pageno"] || 1
    offset = (page - 1) * 20

    query_params =
      URI.encode_query(%{
        "query" => query,
        "rows" => 20,
        "offset" => offset
      })

    search_url = "#{@api_url}?#{query_params}"

    case Req.get(search_url, headers: [{"accept", "application/json"}]) do
      {:ok, %{status: 200} = response} ->
        {:ok, response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def response(%{"message" => %{"items" => items}}) when is_list(items) do
    Enum.map(items, &parse_result/1)
  end

  def response(_), do: []

  defp parse_result(item) do
    title = List.first(item["title"]) || "Untitled"
    url = item["URL"]
    doi = item["DOI"]

    authors =
      Enum.map_join(item["author"] || [], ", ", fn a -> "#{a["given"]} #{a["family"]}" end)

    container = List.first(item["container-title"])
    published_date = parse_date(item["published"])

    content_parts = [
      if(authors != "", do: "Authors: #{authors}"),
      if(container, do: "Journal: #{container}"),
      if(doi, do: "DOI: #{doi}")
    ]

    content = content_parts |> Enum.reject(&is_nil/1) |> Enum.join(" | ")

    %SearchResult{
      url: url,
      title: title,
      content: content,
      published_date: published_date,
      author: authors,
      engine: "crossref"
    }
  end

  defp parse_date(nil), do: nil

  defp parse_date(%{"date-parts" => [[year | rest]]}) do
    month = Enum.at(rest, 0) || 1
    day = Enum.at(rest, 1) || 1

    case Date.new(year, month, day) do
      {:ok, date} -> date
      _ -> nil
    end
  end

  defp parse_date(_), do: nil
end
